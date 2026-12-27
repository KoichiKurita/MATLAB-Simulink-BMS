classdef (TestTags = {'Simulink'}) BalancingModelTest < matlab.unittest.TestCase
    %BALANCINGMODELTEST BalancingSystem（Simulink）と参照実装の一致を検証する

    methods (Test)
        function matchesReferenceImplementation(tc)
            % REQ-BAL-004: Simulinkモデルと参照実装（m関数）の結果が一致する
            mdl = "BalancingSystem";
            if ~exist(mdl, "file")
                buildBalancingModels();
            end
            load_system(mdl);
            tc.addTeardown(@() close_system(mdl, 0));

            n = 3001;   % 300秒（放電の停止を1回以上含む）
            t = (0:n-1).' * 0.1;
            current = zeros(n, 1);
            tempC = 25 * ones(n, 1);
            enableReq = ones(n, 1);

            in = Simulink.SimulationInput(mdl);
            in = in.setModelParameter("StopTime", num2str(t(end)));
            in = in.setExternalInput([t, current, tempC, enableReq]);
            simOut = sim(in);

            ref = bms.simulateBalancing(current, tempC, enableReq);
            tc.verifyEqual(byTime(simOut.yout{1}.Values), ref.Voltage, "AbsTol", 1e-9);
            tc.verifyEqual(byTime(simOut.yout{2}.Values), ref.Soc,     "AbsTol", 1e-9);
            tc.verifyEqual(byTime(simOut.yout{3}.Values), ref.Bleed,   "AbsTol", 1e-9);
        end
    end
end

function data = byTime(ts)
    % 各行が時刻になるように並べる
    data = squeeze(ts.Data);
    if size(data, 1) ~= numel(ts.Time)
        data = data.';
    end
end
