classdef CellFunctionsTest < matlab.unittest.TestCase
    %CELLFUNCTIONSTEST 共通関数（OCV・抵抗・検証関数・シナリオ）の単体テスト

    properties
        Prm
    end

    properties (TestParameter)
        BreakpointIdx = num2cell(1:11);
        SegmentMidSoc = num2cell(0.05:0.1:0.95);
        TempPair = struct( ...
            "freezing_vs_cold", [-20 0], ...
            "cold_vs_ref",      [0 25], ...
            "ref_vs_hot",       [25 45]);
    end

    methods (TestClassSetup)
        function setupParams(tc)
            tc.Prm = bms.defaultCellParams();
        end
    end

    methods (Test)
        % --- OCV ---
        function ocvMatchesTableAtBreakpoints(tc, BreakpointIdx)
            soc = tc.Prm.SocBp(BreakpointIdx);
            tc.verifyEqual(bms.ocv(soc, tc.Prm), tc.Prm.OcvTable(BreakpointIdx), "AbsTol", 1e-12);
        end

        function ocvSaturatesBelowZero(tc)
            tc.verifyEqual(bms.ocv(-0.1, tc.Prm), tc.Prm.OcvTable(1));
        end

        function ocvSaturatesAboveOne(tc)
            tc.verifyEqual(bms.ocv(1.2, tc.Prm), tc.Prm.OcvTable(end));
        end

        function ocvIsMonotonicallyIncreasing(tc)
            v = bms.ocv(linspace(0, 1, 101), tc.Prm);
            tc.verifyGreaterThan(diff(v), 0);
        end

        % --- OCVの傾き ---
        function ocvSlopeMatchesFiniteDifference(tc, SegmentMidSoc)
            h = 1e-4;
            fd = (bms.ocv(SegmentMidSoc + h, tc.Prm) - bms.ocv(SegmentMidSoc - h, tc.Prm)) / (2 * h);
            tc.verifyEqual(bms.ocvSlope(SegmentMidSoc, tc.Prm), fd, "AbsTol", 1e-8);
        end

        % --- 直列抵抗 ---
        function resistanceDecreasesWithTemperature(tc, TempPair)
            rLow  = bms.seriesResistance(TempPair(1), tc.Prm);
            rHigh = bms.seriesResistance(TempPair(2), tc.Prm);
            tc.verifyGreaterThan(rLow, rHigh);
        end

        function resistanceEqualsReferenceAtTRef(tc)
            tc.verifyEqual(bms.seriesResistance(tc.Prm.TRefC, tc.Prm), tc.Prm.R0Ref, "RelTol", 1e-12);
        end

        % --- 検証関数 ---
        function sameLengthValidatorAcceptsEqualLength(tc)
            tc.verifyWarningFree(@() bms.mustBeSameLength(1:3, 4:6));
        end

        function sameLengthValidatorRejectsMismatch(tc)
            tc.verifyError(@() bms.mustBeSameLength(1:3, 1:2), "bms:validators:lengthMismatch");
        end

        % --- シナリオ生成 ---
        function hppcProfileShape(tc)
            [t, current] = bms.hppcProfile();
            tc.verifyNumElements(t, 9900);
            tc.verifyEqual(t(2) - t(1), 0.1, "AbsTol", 1e-12);
            tc.verifyEqual(current(1), 0);
            tc.verifyEqual(max(current), 2.5);
        end

        function pulseScenarioShape(tc)
            [t, current, tempC] = bms.pulseScenario(100);
            tc.verifyNumElements(t, 1001);
            tc.verifyEqual(t(end), 100, "AbsTol", 1e-9);
            tc.verifyEqual(unique(current), [0; 2.5]);
            tc.verifyEqual(tempC, 25 * ones(1001, 1));
        end
    end
end
