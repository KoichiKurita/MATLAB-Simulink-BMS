classdef BmsSystemTest < matlab.unittest.TestCase
    %BMSSYSTEMTEST 統合モデル BmsSystem のシステムテスト（MIL）

    properties
        SocTrue
        SocEst
        SocStd
        K300
    end

    methods (TestClassSetup)
        function runSystem(tc)
            mdl = "BmsSystem";
            if ~exist(mdl, "file")
                buildBmsSystem();
            end
            load_system(mdl);
            tc.addTeardown(@() close_system(mdl, 0));

            prm = bms.defaultCellParams();
            n = round(1000 / prm.Ts) + 1;
            t = (0:n-1).' * prm.Ts;
            current = 2.5 * (mod(t, 20) < 10);
            tempC = 25 * ones(n, 1);

            in = Simulink.SimulationInput(mdl);
            in = in.setModelParameter("StopTime", num2str(t(end)));
            in = in.setExternalInput([t, current, tempC]);
            simOut = sim(in);

            tc.SocTrue = simOut.yout{1}.Values.Data;
            tc.SocEst  = simOut.yout{2}.Values.Data;
            tc.SocStd  = simOut.yout{3}.Values.Data;
            tc.K300    = round(300 / prm.Ts) + 1;
        end
    end

    methods (Test)
        function convergesInClosedLoop(tc)
            % REQ-SYS-001: 統合環境で、300秒以降の推定誤差が2%以内
            k = tc.K300;
            err = abs(tc.SocEst(k:end) - tc.SocTrue(k:end));
            tc.verifyLessThan(err, 0.02);
        end

        function trueSocWithinThreeSigma(tc)
            % REQ-SYS-002: 300秒以降、真値が推定値±3σに収まる割合が95%以上
            k = tc.K300;
            inside = abs(tc.SocEst(k:end) - tc.SocTrue(k:end)) <= 3 * tc.SocStd(k:end);
            tc.verifyGreaterThanOrEqual(mean(inside), 0.95);
        end
    end
end
