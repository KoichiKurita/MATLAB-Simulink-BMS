classdef (TestTags = {'Simulink'}) ScenarioTest < matlab.unittest.TestCase
    %SCENARIOTEST 運転シナリオごとのSOC推定精度を統合モデルで検証する

    properties
        Summary
    end

    properties (TestParameter)
        Name = {"rest", "constant", "pulse", "urban", "cold", "hot"};
    end

    methods (TestClassSetup)
        function runAll(tc)
            tc.Summary = runScenarios();
            tc.addTeardown(@() close_system("BmsSystem", 0));
        end
    end

    methods (Test)
        function estimatesAccurately(tc, Name)
            % REQ-SCN-001: 全シナリオで、300秒以降の誤差1%以内、±3σに95%以上が収まる
            row = tc.Summary(tc.Summary.Scenario == Name, :);
            tc.verifyLessThanOrEqual(row.MaxErrorPct, 1);
            tc.verifyGreaterThanOrEqual(row.Within3Sigma, 0.95);
        end
    end
end
