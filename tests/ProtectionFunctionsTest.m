classdef ProtectionFunctionsTest < matlab.unittest.TestCase
    %PROTECTIONFUNCTIONSTEST しきい値判定 bms.evaluateProtection の単体テスト

    properties
        Pp
    end

    properties (TestParameter)
        FaultCase = struct( ...
            "overVoltage",  struct("V", 4.30, "I", 0, "T",  25, "Code",  1), ...
            "underVoltage", struct("V", 2.80, "I", 0, "T",  25, "Code",  2), ...
            "overCurrent",  struct("V", 3.70, "I", 8, "T",  25, "Code",  4), ...
            "overTemp",     struct("V", 3.70, "I", 0, "T",  65, "Code",  8), ...
            "underTemp",    struct("V", 3.70, "I", 0, "T", -25, "Code", 16));
        WarnCase = struct( ...
            "overVoltage",     struct("V", 4.20, "I",  0, "T", 25), ...
            "underVoltage",    struct("V", 3.00, "I",  0, "T", 25), ...
            "overCurrent",     struct("V", 3.70, "I",  6, "T", 25), ...
            "chargeOverCurr",  struct("V", 3.70, "I", -6, "T", 25), ...
            "overTemp",        struct("V", 3.70, "I",  0, "T", 55));
    end

    methods (TestClassSetup)
        function setupParams(tc)
            tc.Pp = bms.defaultProtectionParams();
        end
    end

    methods (Test)
        function normalValuesGiveNoFlags(tc)
            [isWarn, isFault, code] = bms.evaluateProtection(3.7, 1, 25, tc.Pp);
            tc.verifyFalse(isWarn);
            tc.verifyFalse(isFault);
            tc.verifyEqual(code, 0);
        end

        function detectsEachFault(tc, FaultCase)
            % REQ-PROT-001: 各異常を検知し、異常コードで識別する
            c = FaultCase;
            [isWarn, isFault, code] = bms.evaluateProtection(c.V, c.I, c.T, tc.Pp);
            tc.verifyTrue(isFault);
            tc.verifyTrue(isWarn);
            tc.verifyEqual(code, c.Code);
        end

        function detectsWarningOnly(tc, WarnCase)
            c = WarnCase;
            [isWarn, isFault, code] = bms.evaluateProtection(c.V, c.I, c.T, tc.Pp);
            tc.verifyTrue(isWarn);
            tc.verifyFalse(isFault);
            tc.verifyEqual(code, 0);
        end

        function combinesMultipleFaults(tc)
            % 過電圧（1）と高温（8）が同時なら 9
            [~, ~, code] = bms.evaluateProtection(4.3, 0, 65, tc.Pp);
            tc.verifyEqual(code, 9);
        end
    end
end
