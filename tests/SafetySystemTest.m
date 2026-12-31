classdef (TestTags = {'Simulink'}) SafetySystemTest < matlab.unittest.TestCase
    %SAFETYSYSTEMTEST 故障注入により、診断からコンタクタの遮断までを検証する

    properties
        S       % 故障のない測定値（1 A と 4 A を5秒ごとに切り替え、60秒間）
    end

    properties (TestParameter)
        % 診断できる状態になる時刻と、期待する異常コード
        SensorFault = struct( ...
            "open",  struct("Kind", "open",  "Onset", 20, "Code",  66), ...   % 断線（64）＋低電圧（2）
            "stuck", struct("Kind", "stuck", "Onset", 25, "Code", 128));      % 電流が変わる25秒から
    end

    methods (TestClassSetup)
        function loadModels(tc)
            t = (0:600).' * 0.1;
            tc.S = bms.simulateMeasurement(1 + 3 * (mod(t, 10) >= 5), 25 * ones(size(t)));
            for mdl = ["SensorDiagnostics" "SafetySystem"]
                load_system(mdl);
                tc.addTeardown(@() close_system(mdl, 0));
            end
        end
    end

    methods (Test)
        function diagnosticsMatchReference(tc)
            % REQ-DIAG-006: Simulinkモデルと参照実装（m関数）の結果が一致する
            s = bms.injectFault(tc.S, "stuck", 10, 28);
            s = bms.injectFault(s, "loss", 33, 41);
            s = bms.injectFault(s, "open", 50, 52);
            in = Simulink.SimulationInput("SensorDiagnostics");
            in = in.setModelParameter("StopTime", num2str(s.Time(end)));
            in = in.setExternalInput([s.Time, s.Voltage, s.Current, s.TempC, s.FrameOk]);
            simOut = sim(in);

            ref = bms.simulateDiagnostics(s);
            tc.verifyEqual(unique(ref.DiagCode), [0; 32; 64; 128]);   % 3種類の故障をすべて含む
            tc.verifyEqual(simOut.yout{1}.Values.Data, s.Voltage,    "AbsTol", 1e-9);
            tc.verifyEqual(simOut.yout{2}.Values.Data, ref.Current,  "AbsTol", 1e-9);
            tc.verifyEqual(simOut.yout{3}.Values.Data, ref.TempC,    "AbsTol", 1e-9);
            tc.verifyEqual(simOut.yout{4}.Values.Data, ref.DiagCode, "AbsTol", 1e-9);
        end

        function healthyOperationKeepsContactorClosed(tc)
            out = runSafetySystem(tc.S);
            tc.verifyEqual(out.Contactor, ones(size(out.Time)));
            tc.verifyEqual(out.State, zeros(size(out.Time)));
        end

        function tripsOnCommunicationLoss(tc)
            % REQ-DIAG-005: 通信が途絶したら、1.5秒以内にコンタクタを開く
            out = runSafetySystem(bms.injectFault(tc.S, "loss", 20));
            tc.verifyTrip(out, 20, 32);
        end

        function detectsSensorFault(tc, SensorFault)
            % REQ-DIAG-005: 断線・固着を診断できたら、1.5秒以内にコンタクタを開く
            out = runSafetySystem(bms.injectFault(tc.S, SensorFault.Kind, 20));
            tc.verifyTrip(out, SensorFault.Onset, SensorFault.Code);
        end

        function shortLossDoesNotTrip(tc)
            % REQ-DIAG-004: 短い受信抜けでは遮断しない
            out = runSafetySystem(bms.injectFault(tc.S, "loss", 20, 20.35));
            tc.verifyEqual(out.Contactor, ones(size(out.Time)));
        end

        function recoversOnlyAfterReset(tc)
            % REQ-DIAG-005: 通信が戻っても自動では復帰せず、リセットで復帰する
            t = tc.S.Time;
            reset = double((t >= 24 & t < 24.5) | (t >= 40 & t < 40.5));
            out = runSafetySystem(bms.injectFault(tc.S, "loss", 20, 30), Reset=reset);
            tc.verifyEqual(unique(out.Contactor(t >= 22 & t < 40)), 0);   % 途絶中のリセットは無視
            tc.verifyEqual(out.Contactor(end), 1);
            tc.verifyEqual(out.FaultCode(end), 0);
        end
    end

    methods (Access = private)
        function verifyTrip(tc, out, onset, code)
            tripTime = out.Time(find(out.Contactor == 0, 1));
            tc.assertNotEmpty(tripTime, "コンタクタが開いていない");
            tc.verifyGreaterThanOrEqual(tripTime - onset, 0.5 - 1e-9);
            tc.verifyLessThanOrEqual(tripTime - onset, 1.5 + 1e-9);
            tc.verifyEqual(out.Contactor(end), 0);
            tc.verifyEqual(out.FaultCode(end), code);
        end
    end
end
