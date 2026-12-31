%DEMOEKFROBUSTNESS EKFの改善前後で、初期SOCごとの推定誤差を比較する（README用の図を出力）

result = compareEkfRobustness();

fig = figure("Visible", "off", "Position", [100 100 800 400]);
ax = axes(fig);
bar(ax, [result.BeforePct, result.AfterPct]);
yline(ax, 1, "r--");
xticklabels(ax, string(result.InitialSocPct));
xlabel(ax, "実際の初期SOC [%]（推定の初期値は70%）");
ylabel(ax, "300秒以降の最大誤差 [%]");
legend(ax, "改善前（EKF）", "改善後（反復EKF）", "目標 1%", "Location", "northeast");
title(ax, "初期SOCに対するSOC推定の頑健性");
grid(ax, "on");

root = currentProject().RootFolder;
exportgraphics(fig, fullfile(root, "docs", "images", "ekf_robustness.png"), "Resolution", 150);
close(fig);
disp(result)
