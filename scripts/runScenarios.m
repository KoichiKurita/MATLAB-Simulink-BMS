function summary = runScenarios(opts)
%RUNSCENARIOS 統合モデル BmsSystem で全シナリオを一括実行し、推定精度を集計する
%   parsim を使うため、Parallel Computing Toolbox があれば並列、なければ順番に実行する。
%   指標は、推定が落ち着く300秒以降で計算する。

    arguments
        opts.Names (1,:) string = ["rest" "constant" "pulse" "urban" "cold" "hot"]
    end

    mdl = "BmsSystem";
    load_system(mdl);
    n = numel(opts.Names);
    in = repmat(Simulink.SimulationInput(mdl), n, 1);
    for k = 1:n
        [t, current, tempC] = bms.drivingScenario(opts.Names(k));
        in(k) = in(k).setModelParameter("StopTime", num2str(t(end)));
        in(k) = in(k).setExternalInput([t, current, tempC]);
        % シナリオごとに異なるノイズを使い、シード固定で再現できるようにする
        in(k) = in(k).setBlockParameter(mdl + "/VoltageNoise", "Seed", num2str(k));
    end

    out = parsim(in, "ShowProgress", "off");

    MaxErrorPct = zeros(n, 1);
    RmsePct = zeros(n, 1);
    Within3Sigma = zeros(n, 1);
    EndSocPct = zeros(n, 1);
    for k = 1:n
        if ~isempty(out(k).ErrorMessage)
            error("bms:runScenarios:simulationFailed", "%s: %s", ...
                opts.Names(k), out(k).ErrorMessage);
        end
        time    = out(k).yout{1}.Values.Time;
        socTrue = out(k).yout{1}.Values.Data;
        err     = out(k).yout{2}.Values.Data - socTrue;
        sigma   = out(k).yout{3}.Values.Data;
        settled = time >= 300;

        MaxErrorPct(k)  = 100 * max(abs(err(settled)));
        RmsePct(k)      = 100 * sqrt(mean(err(settled).^2));
        Within3Sigma(k) = mean(abs(err(settled)) <= 3 * sigma(settled));
        EndSocPct(k)    = 100 * socTrue(end);
    end

    Scenario = opts.Names.';
    summary = table(Scenario, MaxErrorPct, RmsePct, Within3Sigma, EndSocPct);
end
