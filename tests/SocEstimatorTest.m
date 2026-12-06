classdef SocEstimatorTest < matlab.unittest.TestCase
    %SOCESTIMATORTEST EKFによるSOC推定（bms.SocEstimator）のテスト

    properties
        Prm
        Truth
        Current
        TempC
        VMeas
        K300
    end

    methods (TestClassSetup)
        function makeScenario(tc)
            % 10秒放電・10秒休止を1000秒、電圧に 5 mV のセンサーノイズを付加
            tc.Prm = bms.defaultCellParams();
            [t, tc.Current, tc.TempC] = bms.pulseScenario(1000);
            tc.Truth = bms.simulateCell(tc.Current, tc.TempC);
            tc.K300 = round(300 / tc.Prm.Ts) + 1;

            s = rng;
            tc.addTeardown(@() rng(s));
            rng(0, "twister");
            tc.VMeas = tc.Truth.Voltage + 0.005 * randn(size(t));
        end
    end

    methods (Test)
        function convergesFromWrongInitialSoc(tc)
            % REQ-EKF-001: 初期SOC誤差20%から300秒以内に誤差2%以内へ収束する
            out = bms.SocEstimator().run(tc.Current, tc.VMeas, tc.TempC);
            err = abs(out.Soc(tc.K300:end) - tc.Truth.Soc(tc.K300:end));
            tc.verifyLessThan(err, 0.02);
        end

        function rmseAfterConvergence(tc)
            % REQ-EKF-003: 収束後（300秒以降）のRMSEが1%以下
            out = bms.SocEstimator().run(tc.Current, tc.VMeas, tc.TempC);
            rmse = sqrt(mean((out.Soc(tc.K300:end) - tc.Truth.Soc(tc.K300:end)).^2));
            tc.verifyLessThan(rmse, 0.01);
        end

        function uncertaintyShrinks(tc)
            % 観測を取り込むにつれて推定の不確かさ（σ）が小さくなる
            out = bms.SocEstimator().run(tc.Current, tc.VMeas, tc.TempC);
            tc.verifyLessThan(out.SocStd(end), out.SocStd(1));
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

        function rejectsLengthMismatch(tc)
            est = bms.SocEstimator();
            tc.verifyError(@() est.run(zeros(3, 1), zeros(2, 1), zeros(3, 1)), ...
                "bms:validators:lengthMismatch");
        end
    end
end
