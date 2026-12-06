%DEMOSOCESTIMATION EKFによるSOC推定のデモ（README用の図を docs/images に出力）

prm = bms.defaultCellParams();
n = round(1000 / prm.Ts) + 1;
t = (0:n-1).' * prm.Ts;
current = 2.5 * (mod(t, 20) < 10);
tempC = 25 * ones(n, 1);
truth = bms.simulateCell(current, tempC);

rng(0, "twister");
vMeas = truth.Voltage + 0.005 * randn(n, 1);

est = bms.SocEstimator();
out = est.run(current, vMeas, tempC);

fig = figure("Visible", "off", "Position", [100 100 800 600]);
tl = tiledlayout(fig, 2, 1);

ax1 = nexttile(tl);
plot(ax1, t, truth.Soc * 100, "k", "LineWidth", 1.5);
hold(ax1, "on");
plot(ax1, t, out.Soc * 100, "b");
plot(ax1, t, (out.Soc + 3 * out.SocStd) * 100, "b:");
plot(ax1, t, (out.Soc - 3 * out.SocStd) * 100, "b:");
ylabel(ax1, "SOC [%]");
legend(ax1, "真値", "推定値", "±3σ", "Location", "northeast");
grid(ax1, "on");

ax2 = nexttile(tl);
plot(ax2, t, (out.Soc - truth.Soc) * 100);
yline(ax2, [-2 2], "r--");
ylabel(ax2, "推定誤差 [%]");
xlabel(ax2, "時間 [s]");
grid(ax2, "on");

title(tl, "EKFによるSOC推定（初期SOC誤差 20%、電圧ノイズ 5 mV）");

root = currentProject().RootFolder;
exportgraphics(fig, fullfile(root, "docs", "images", "soc_estimation.png"), "Resolution", 150);
close(fig);
