classdef SocEstimatorModelTest < matlab.unittest.TestCase
    %SOCESTIMATORMODELTEST SocEstimatorModel（Simulink）と bms.SocEstimator の一致を検証する

    methods (Test)
        function matchesReferenceImplementation(tc)
            % REQ-EKF-004: Simulinkモデルと参照実装（m関数）の推定結果が一致する
            mdl = "SocEstimatorModel";
            if ~exist(mdl, "file")
                buildSocEstimatorModel();
            end
            load_system(mdl);
            tc.addTeardown(@() close_system(mdl, 0));

            prm = bms.defaultCellParams();
            n = round(200 / prm.Ts) + 1;
            t = (0:n-1).' * prm.Ts;
            current = 2.5 * (mod(t, 20) < 10);
            tempC = 25 * ones(n, 1);
            truth = bms.simulateCell(current, tempC);

            s = rng;
            tc.addTeardown(@() rng(s));
            rng(0, "twister");
            vMeas = truth.Voltage + 0.005 * randn(n, 1);

            in = Simulink.SimulationInput(mdl);
            in = in.setModelParameter("StopTime", num2str(t(end)));
            in = in.setExternalInput([t, current, vMeas, tempC]);
            simOut = sim(in);

            est = bms.SocEstimator();
            ref = est.run(current, vMeas, tempC);

            tc.verifyEqual(simOut.yout{1}.Values.Data, ref.Soc,    "AbsTol", 1e-9);
            tc.verifyEqual(simOut.yout{2}.Values.Data, ref.SocStd, "AbsTol", 1e-9);
        end
    end
end
