classdef DiagnosticFunctionsTest < matlab.unittest.TestCase
    %DIAGNOSTICFUNCTIONSTEST 故障診断（通信途絶・断線・固着）の単体テスト

    properties
        S       % 故障のない測定値（1 A と 4 A を5秒ごとに切り替え、60秒間）
    end

    properties (TestParameter)
        Scenario = {"rest", "constant", "pulse", "urban", "cold", "hot"};
        OpenVoltage = struct("low", 0, "high", 5);
        Combination = struct( ...
            "none",      struct("In", [0 0 0],  "Diag",  0, "Out", [0 0 0]), ...
            "warnOnly",  struct("In", [1 0 0],  "Diag",  0, "Out", [1 0 0]), ...
            "faultOnly", struct("In", [1 1 1],  "Diag",  0, "Out", [1 1 1]), ...
            "diagOnly",  struct("In", [0 0 0],  "Diag", 32, "Out", [1 1 32]), ...
            "both",      struct("In", [1 1 2],  "Diag", 64, "Out", [1 1 66]));
    end

    methods (TestClassSetup)
        function setupMeasurement(tc)
            t = (0:600).' * 0.1;
            tc.S = bms.simulateMeasurement(1 + 3 * (mod(t, 10) >= 5), 25 * ones(size(t)));
        end
    end

    methods (Test)
        function healthySensorsGiveNoFault(tc, Scenario)
            % REQ-DIAG-004: 正常な運転と、20 mVのノイズでは故障と判定しない
            [~, current, tempC] = bms.drivingScenario(Scenario);
            s = bms.simulateMeasurement(current, tempC);
            out = bms.simulateDiagnostics(s);
            tc.verifyEqual(nnz(out.DiagCode), 0);
            tc.verifyEqual(out.Current, current);

            state = rng(0, "twister");
            tc.addTeardown(@() rng(state));
            out = bms.simulateDiagnostics(bms.injectFault(s, "noise", 0));
            tc.verifyEqual(nnz(out.DiagCode), 0);
        end

        function detectsCommunicationLoss(tc)
            % REQ-DIAG-001: 5回続けて届かなければ途絶とし、その間は最後の値を保持する
            out = bms.simulateDiagnostics(bms.injectFault(tc.S, "loss", 22));
            tc.verifyEqual(out.Time(find(out.DiagCode, 1)), 22.4, "AbsTol", 1e-9);
            tc.verifyEqual(unique(out.DiagCode), [0; 32]);
            lost = out.Time >= 22;
            tc.verifyEqual(unique(out.Current(lost)), 1);
            tc.verifyEqual(unique(out.TempC(lost)), 25);
        end

        function toleratesShortLoss(tc)
            % REQ-DIAG-004: 4回までの受信抜けは、電流の変化と重なっても故障としない
            out = bms.simulateDiagnostics(bms.injectFault(tc.S, "loss", 20, 20.35));
            tc.verifyEqual(nnz(out.DiagCode), 0);
        end

        function detectsOpenCircuit(tc, OpenVoltage)
            % REQ-DIAG-002: 有効範囲を外れた電圧を断線とする
            s = tc.S;
            s.Voltage(s.Time >= 20) = OpenVoltage;
            out = bms.simulateDiagnostics(s);
            tc.verifyEqual(out.DiagCode, 64 * double(s.Time >= 20));
        end

        function detectsStuckSensor(tc)
            % REQ-DIAG-003: 電流が変わったのに、電圧が0.5秒動かなければ固着とする
            out = bms.simulateDiagnostics(bms.injectFault(tc.S, "stuck", 20));
            tc.verifyEqual(out.Time(find(out.DiagCode, 1)), 25.4, "AbsTol", 1e-9);
            tc.verifyEqual(unique(out.DiagCode), [0; 128]);
        end

        function stuckNeedsCurrentChange(tc)
            % 電流が一定の間は、固着かどうかを判断できない（診断の限界の確認）
            n = 601;
            s = bms.simulateMeasurement(ones(n, 1), 25 * ones(n, 1));
            out = bms.simulateDiagnostics(bms.injectFault(s, "stuck", 20));
            tc.verifyEqual(nnz(out.DiagCode), 0);
        end

        function mergesDiagnosticFault(tc, Combination)
            % REQ-DIAG-005: 診断の結果を、しきい値の異常と組み合わせる
            c = Combination;
            [isWarn, isFault, code] = bms.addDiagnosticFault( ...
                c.In(1) > 0, c.In(2) > 0, c.In(3), c.Diag);
            tc.verifyEqual([double(isWarn), double(isFault), code], c.Out);
        end

        function rejectsEmptyFaultRange(tc)
            tc.verifyError(@() bms.injectFault(tc.S, "open", 100), "bms:injectFault:emptyRange");
        end
    end
end
