%DEMOEKFROBUSTNESS EKFの改善前後で、初期SOCごとの推定誤差を比較する（README用の図を出力）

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

fig = figure("Visible", "off", "Position", [100 100 800 400]);
ax = axes(fig);
bar(ax, maxErrorPct);
yline(ax, 1, "r--");
xticklabels(ax, string(socs * 100));
xlabel(ax, "実際の初期SOC [%]（推定の初期値は70%）");
ylabel(ax, "300秒以降の最大誤差 [%]");
legend(ax, "改善前（EKF）", "改善後（反復EKF）", "目標 1%", "Location", "northeast");
title(ax, "初期SOCに対するSOC推定の頑健性");
grid(ax, "on");

root = currentProject().RootFolder;
exportgraphics(fig, fullfile(root, "docs", "images", "ekf_robustness.png"), "Resolution", 150);
close(fig);

disp(table(100 * socs.', maxErrorPct(:, 1), maxErrorPct(:, 2), ...
    VariableNames=["InitialSocPct" "BeforePct" "AfterPct"]))
