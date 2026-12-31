classdef (TestTags = {'Simulink'}) ProtectionModelTest < matlab.unittest.TestCase
    %PROTECTIONMODELTEST 保護制御モデル ProtectionModel（Stateflow）のテスト

    properties (Constant)
        Ts = 0.1
    end

    properties (TestParameter)
        FaultCase = struct( ...
            "overVoltage",  struct("V", 4.30, "I", 0, "T",  25, "Code",  1), ...
            "underVoltage", struct("V", 2.80, "I", 0, "T",  25, "Code",  2), ...
            "overCurrent",  struct("V", 3.70, "I", 8, "T",  25, "Code",  4), ...
            "overTemp",     struct("V", 3.70, "I", 0, "T",  65, "Code",  8), ...
            "underTemp",    struct("V", 3.70, "I", 0, "T", -25, "Code", 16));
    end

    methods (TestClassSetup)
        function loadModel(tc)
            mdl = "ProtectionModel";
            if ~exist(mdl, "file")
                buildProtectionModel();
            end
            load_system(mdl);
            tc.addTeardown(@() close_system(mdl, 0));
        end
    end

    methods (Test)
        function normalOperationStaysNormal(tc)
            s = tc.baseScenario(5);
            out = tc.runScenario(s);
            tc.verifyEqual(out.State, zeros(size(out.t)));
            tc.verifyEqual(out.Contactor, ones(size(out.t)));
        end

        function detectsAndLatchesFault(tc, FaultCase)
            % REQ-PROT-001/002/004: 異常を確定してコンタクタを開き、条件が戻ってもラッチする
            c = FaultCase;
            s = tc.baseScenario(8);
            w = s.t >= 1 & s.t < 3;          % 1〜3秒だけ異常
            s.V(w) = c.V;  s.I(w) = c.I;  s.T(w) = c.T;
            out = tc.runScenario(s);

            tFault = out.t(find(out.State == 2, 1));
            tc.verifyNotEmpty(tFault, "異常が確定していない");
            tc.verifyGreaterThanOrEqual(tFault - 1, 0.5 - 1e-9);   % デバウンス時間より前に確定しない
            tc.verifyLessThanOrEqual(tFault - 1, 0.8 + 1e-9);      % 警告経由でも0.8秒以内に確定
            tc.verifyEqual(out.Contactor(end), 0);                 % 条件が戻っても開いたまま
            tc.verifyEqual(out.FaultCode(end), c.Code);
        end

        function shortSpikeDoesNotTrip(tc)
            % REQ-PROT-003: 0.5秒未満の一時的な異常では遮断しない
            s = tc.baseScenario(5);
            s.V(s.t >= 1 & s.t < 1.3) = 4.30;
            out = tc.runScenario(s);
            tc.verifyLessThanOrEqual(max(out.State), 1);
            tc.verifyEqual(out.Contactor, ones(size(out.t)));
        end

        function warningClearsAfterRecovery(tc)
            % REQ-PROT-005: 警告は、解消してから1秒継続したら解除する
            s = tc.baseScenario(6);
            s.V(s.t >= 1 & s.t < 3) = 4.20;   % 警告レベル（異常レベル未満）
            out = tc.runScenario(s);
            tc.verifyEqual(max(out.State), 1);
            tc.verifyEqual(out.State(out.t >= 3 & out.t < 3.9), ones(nnz(out.t >= 3 & out.t < 3.9), 1));
            tc.verifyEqual(out.State(end), 0);
            tc.verifyEqual(out.Contactor, ones(size(out.t)));
        end

        function resetRecoversOnlyWhenSafe(tc)
            % REQ-PROT-004: リセット入力があり、かつ正常なときだけ復帰する
            s = tc.baseScenario(8);
            s.V(s.t >= 1 & s.t < 3) = 4.30;
            s.Reset(s.t >= 2.5 & s.t < 2.7) = 1;   % 異常が続いている間のリセット → 無視
            s.Reset(s.t >= 5.0 & s.t < 5.2) = 1;   % 正常に戻ってからのリセット → 復帰
            out = tc.runScenario(s);

            tc.verifyEqual(out.State(out.t >= 2.7 & out.t < 5.0), ...
                2 * ones(nnz(out.t >= 2.7 & out.t < 5.0), 1));
            tc.verifyEqual(out.State(end), 0);
            tc.verifyEqual(out.Contactor(end), 1);
            tc.verifyEqual(out.FaultCode(end), 0);
        end
    end

    methods (Access = private)
        function s = baseScenario(tc, durationS)
            % 正常な運転条件（3.7 V・1 A・25 degC）が続くシナリオ
            n = round(durationS / tc.Ts) + 1;
            s.t = (0:n-1).' * tc.Ts;
            s.V = 3.7 * ones(n, 1);
            s.I = 1.0 * ones(n, 1);
            s.T = 25  * ones(n, 1);
            s.Reset = zeros(n, 1);
        end

        function out = runScenario(~, s)
            in = Simulink.SimulationInput("ProtectionModel");
            in = in.setModelParameter("StopTime", num2str(s.t(end)));
            in = in.setExternalInput([s.t, s.V, s.I, s.T, zeros(size(s.t)), s.Reset]);
            simOut = sim(in);
            out.t         = s.t;
            out.Contactor = simOut.yout{1}.Values.Data;
            out.State     = simOut.yout{2}.Values.Data;
            out.FaultCode = simOut.yout{3}.Values.Data;
        end
    end
end
