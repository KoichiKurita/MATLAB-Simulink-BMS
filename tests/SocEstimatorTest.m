classdef SocEstimatorTest < matlab.unittest.TestCase
    %SOCESTIMATORTEST EKFによるSOC推定のテスト

    properties
        Prm
        Truth
        Current
        TempC
        VMeas
    end

    methods (TestClassSetup)
        function makeScenario(tc)
            % 10秒放電・10秒休止を1000秒、電圧に 5 mV のセンサーノイズを付加
            tc.Prm = bms.defaultCellParams();
            n = round(1000 / tc.Prm.Ts) + 1;
            t = (0:n-1).' * tc.Prm.Ts;
            tc.Current = 2.5 * (mod(t, 20) < 10);
            tc.TempC = 25 * ones(n, 1);
            tc.Truth = bms.simulateCell(tc.Current, tc.TempC);

            s = rng;
            tc.addTeardown(@() rng(s));
            rng(0, "twister");
            tc.VMeas = tc.Truth.Voltage + 0.005 * randn(n, 1);
        end
    end

    methods (Test)
        function ocvSlopeMatchesFiniteDifference(tc)
            h = 1e-3;
            fd = (bms.ocv(0.55 + h, tc.Prm) - bms.ocv(0.55 - h, tc.Prm)) / (2 * h);
            tc.verifyEqual(bms.ocvSlope(0.55, tc.Prm), fd, "AbsTol", 1e-9);
        end

        function convergesFromWrongInitialSoc(tc)
            % REQ-EKF-001: 初期SOC誤差20%から300秒以内に誤差2%以内へ収束する
            est = bms.SocEstimator();
            out = est.run(tc.Current, tc.VMeas, tc.TempC);
            k300 = round(300 / tc.Prm.Ts) + 1;
            err = abs(out.Soc(k300:end) - tc.Truth.Soc(k300:end));
            tc.verifyLessThan(err, 0.02);
        end

        function rmseAfterConvergence(tc)
            % REQ-EKF-003: 収束後（300秒以降）のRMSEが1%以下
            est = bms.SocEstimator();
            out = est.run(tc.Current, tc.VMeas, tc.TempC);
            k300 = round(300 / tc.Prm.Ts) + 1;
            rmse = sqrt(mean((out.Soc(k300:end) - tc.Truth.Soc(k300:end)).^2));
            tc.verifyLessThan(rmse, 0.01);
        end

        function covarianceStaysSymmetricPositiveDefinite(tc)
            % REQ-EKF-002: 誤差共分散が対称正定値を保つ
            est = bms.SocEstimator();
            est.run(tc.Current, tc.VMeas, tc.TempC);
            P = est.Covariance;
            tc.verifyLessThan(norm(P - P.', "fro"), 1e-12);
            tc.verifyGreaterThan(eig(P), 0);
        end

        function resetRestoresInitialState(tc)
            est = bms.SocEstimator();
            est.step(2.5, 3.9, 25);
            est.reset();
            tc.verifyEqual(est.State, est.EkfParams.X0);
            tc.verifyEqual(est.Covariance, est.EkfParams.P0);
        end

        function rejectsNonFiniteInput(tc)
            est = bms.SocEstimator();
            tc.verifyError(@() est.step(NaN, 3.9, 25), "MATLAB:validators:mustBeFinite");
        end
    end
end
