%DEMOCELLBALANCING セルバランス制御のデモ（README用の図を docs/images に出力）

n = 15001;
out = bms.simulateBalancing(zeros(n, 1), 25 * ones(n, 1), ones(n, 1));
spread = max(out.Soc, [], 2) - min(out.Soc, [], 2);

fig = figure("Visible", "off", "Position", [100 100 800 600]);
tl = tiledlayout(fig, 2, 1);

ax1 = nexttile(tl);
plot(ax1, out.Time, out.Soc * 100, "LineWidth", 1.2);
ylabel(ax1, "SOC [%]");
legend(ax1, "セル" + (1:4), "Location", "northeast");
grid(ax1, "on");

ax2 = nexttile(tl);
plot(ax2, out.Time, spread * 100, "LineWidth", 1.2);
yline(ax2, 1, "r--");
ylabel(ax2, "SOCのばらつき [%]");
xlabel(ax2, "時間 [s]");
ylim(ax2, [0 3.5]);
grid(ax2, "on");

title(tl, sprintf("パッシブセルバランス（ばらつき %.1f%% → %.2f%%）", ...
    spread(1) * 100, spread(end) * 100));

root = currentProject().RootFolder;
exportgraphics(fig, fullfile(root, "docs", "images", "cell_balancing.png"), "Resolution", 150);
close(fig);
