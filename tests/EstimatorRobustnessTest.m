classdef EstimatorRobustnessTest < matlab.unittest.TestCase
    %ESTIMATORROBUSTNESSTEST 初期SOC・ノイズ・電流誤差に対するSOC推定の頑健性

    properties (TestParameter)
        InitialSoc = {0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.8, 0.98};
    end

    methods (Test)
        function convergesFromAnySoc(tc, InitialSoc)
            % REQ-SCN-002: 実際の初期SOCによらず、300秒以降の誤差が1%以内
            tc.verifyLessThanOrEqual(tc.maxError(InitialSoc, 0.005, 0), 0.01);
        end

        function toleratesHighVoltageNoise(tc)
            % REQ-SCN-003: 電圧ノイズが想定の4倍（20 mV）でも誤差1%以内
            tc.verifyLessThanOrEqual(tc.maxError(0.9, 0.020, 0), 0.01);
        end

        function toleratesCurrentOffset(tc)
            % REQ-SCN-003: 電流センサーに0.1 Aのずれがあっても誤差1%以内
            tc.verifyLessThanOrEqual(tc.maxError(0.9, 0.005, 0.1), 0.01);
        end
    end

    methods (Access = private)
        function e = maxError(tc, soc0, noiseStdV, currentOffsetA)
            [t, current, tempC] = bms.drivingScenario("pulse");
            truth = bms.simulateCell(current, tempC, InitialState=[soc0; 0; 0]);

            s = rng;
            tc.addTeardown(@() rng(s));
            rng(0, "twister");
            vMeas = truth.Voltage + noiseStdV * randn(size(t));

            out = bms.SocEstimator().run(current + currentOffsetA, vMeas, tempC);
            settled = t >= 300;
            e = max(abs(out.Soc(settled) - truth.Soc(settled)));
        end
    end
end
