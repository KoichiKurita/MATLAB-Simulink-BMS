function result = compareEkfRobustness()
%COMPAREEKFROBUSTNESS EKFの改善前後で、初期SOCごとの最大誤差（300秒以降）を比較する

    socs = [0.1 0.2 0.3 0.4 0.5 0.6 0.8 0.9 0.98];
    after  = bms.defaultEkfParams();
    before = after;
    before.R = 0.005^2;      % 改善前：センサー誤差だけを見込む
    before.NumIter = 1;      % 改善前：線形化は1回だけ
    settings = {before, after};

    [t, current, tempC] = bms.drivingScenario("pulse");
    settled = t >= 300;
    maxErrorPct = zeros(numel(socs), numel(settings));
    for i = 1:numel(socs)
        truth = bms.simulateCell(current, tempC, InitialState=[socs(i); 0; 0]);
        rng(0, "twister");
        vMeas = truth.Voltage + 0.005 * randn(size(t));
        for j = 1:numel(settings)
            out = bms.SocEstimator(EkfParams=settings{j}).run(current, vMeas, tempC);
            maxErrorPct(i, j) = 100 * max(abs(out.Soc(settled) - truth.Soc(settled)));
        end
    end

    result = table(round(100 * socs.'), maxErrorPct(:, 1), maxErrorPct(:, 2), ...
        VariableNames=["InitialSocPct" "BeforePct" "AfterPct"]);
end
