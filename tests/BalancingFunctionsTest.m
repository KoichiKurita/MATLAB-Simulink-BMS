classdef BalancingFunctionsTest < matlab.unittest.TestCase
    %BALANCINGFUNCTIONSTEST セルバランス制御とパックモデルのテスト

    properties
        Prm
        Bp
        Out
    end

    properties (TestParameter)
        BlockedCase = struct( ...
            "disabled",    struct("V", 3.9, "I", 0, "T", 25, "En", 0), ...
            "highCurrent", struct("V", 3.9, "I", 1, "T", 25, "En", 1), ...
            "lowVoltage",  struct("V", 3.4, "I", 0, "T", 25, "En", 1), ...
            "highTemp",    struct("V", 3.9, "I", 0, "T", 50, "En", 1));
    end

    methods (TestClassSetup)
        function runScenario(tc)
            tc.Prm = bms.defaultCellParams();
            tc.Bp  = bms.defaultBalanceParams();
            n = 15001;   % 1500秒
            tc.Out = bms.simulateBalancing(zeros(n, 1), 25 * ones(n, 1), ones(n, 1));
        end
    end

    methods (Test)
        function bleedsOnlyHighCells(tc)
            v = [3.930; 3.905; 3.900; 3.920];
            bleed = bms.balanceControl(v, zeros(4, 1), 0, 25, 1, tc.Bp);
            tc.verifyEqual(bleed, [1; 0; 0; 1]);
        end

        function hysteresisKeepsBleeding(tc)
            v = [3.930; 3.905; 3.900; 3.920];
            bleed = bms.balanceControl(v, [0; 1; 0; 0], 0, 25, 1, tc.Bp);
            tc.verifyEqual(bleed, [1; 1; 0; 1]);
        end

        function stopsNearBalance(tc)
            v = [3.901; 3.900; 3.900; 3.900];
            bleed = bms.balanceControl(v, ones(4, 1), 0, 25, 1, tc.Bp);
            tc.verifyEqual(bleed, zeros(4, 1));
        end

        function blockedWhenNotAllowed(tc, BlockedCase)
            % REQ-BAL-003: 安全条件を満たさないときは放電しない
            c = BlockedCase;
            v = c.V + [0.03; 0; 0; 0.02];
            bleed = bms.balanceControl(v, ones(4, 1), c.I, c.T, c.En, tc.Bp);
            tc.verifyEqual(bleed, zeros(4, 1));
        end

        function packWithoutBleedMatchesCell(tc)
            x = [0.8; 0.01; 0.005];
            [xRef, vRef] = bms.cellModelStep(x, 2.5, 25, tc.Prm);
            [xNext, v] = bms.packModelStep(repmat(x, 1, 4), 2.5, 25, zeros(4, 1), tc.Prm, tc.Bp);
            tc.verifyEqual(xNext, repmat(xRef, 1, 4), "AbsTol", 1e-12);
            tc.verifyEqual(v, repmat(vRef, 4, 1), "AbsTol", 1e-12);
        end

        function bleedCurrentFollowsOhmsLaw(tc)
            x = [0.8; 0; 0];
            [xNext, v] = bms.packModelStep(x, 0, 25, 1, tc.Prm, tc.Bp);
            expected = v / tc.Bp.BleedOhm * tc.Prm.Ts / (3600 * tc.Prm.CapacityAh);
            tc.verifyEqual(x(1) - xNext(1), expected, "RelTol", 1e-6);
        end

        function balancesPack(tc)
            % REQ-BAL-001: 3%のSOCばらつきを1500秒以内に1%以下にする
            spread = max(tc.Out.Soc, [], 2) - min(tc.Out.Soc, [], 2);
            tc.verifyEqual(spread(1), 0.03, "AbsTol", 1e-12);
            tc.verifyLessThanOrEqual(spread(end), 0.01);
        end

        function doesNotChatter(tc)
            % REQ-BAL-002: 各セルの放電の切り替えは1回以下（開始後に止まるだけ）
            switches = sum(abs(diff(tc.Out.Bleed)), 1);
            tc.verifyLessThanOrEqual(switches, 1);
        end

        function disabledKeepsSpread(tc)
            n = 1000;
            out = bms.simulateBalancing(zeros(n, 1), 25 * ones(n, 1), zeros(n, 1));
            tc.verifyEqual(out.Soc(end, :), tc.Bp.InitialSoc.', "AbsTol", 1e-12);
        end

        function rejectsInvalidSoc(tc)
            tc.verifyError(@() bms.simulateBalancing(0, 25, 1, InitialSoc=[0.5; 1.2]), ...
                "bms:validators:socOutOfRange");
        end
    end
end
