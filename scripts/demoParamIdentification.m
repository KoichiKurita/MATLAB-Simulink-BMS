%DEMOPARAMIDENTIFICATION パラメータ同定のデモ（README用の図を docs/images に出力）

% 既定値からずらしたパラメータを「実際の電池」とみなす
trueParams = bms.defaultCellParams();
trueParams.R0Ref = trueParams.R0Ref * 1.3;
trueParams.R1    = trueParams.R1    * 0.8;
trueParams.C1    = trueParams.C1    * 1.2;
trueParams.R2    = trueParams.R2    * 1.25;
trueParams.C2    = trueParams.C2    * 0.7;

[t, current] = bms.hppcProfile();
tempC = 25 * ones(size(current));
truth = bms.simulateCell(current, tempC, Params=trueParams);

rng(0, "twister");
vMeas = truth.Voltage + 0.005 * randn(size(current));

[prm, info] = bms.identifyParams(current, vMeas, tempC);
fitted = bms.simulateCell(current, tempC, Params=prm);

% 図
fig = figure("Visible", "off", "Position", [100 100 800 600]);
tl = tiledlayout(fig, 2, 1);

ax1 = nexttile(tl);
plot(ax1, t, vMeas, ".", "Color", [0.6 0.6 0.6], "MarkerSize", 2);
hold(ax1, "on");
plot(ax1, t, fitted.Voltage, "b", "LineWidth", 1.2);
ylabel(ax1, "端子電圧 [V]");
legend(ax1, "測定値（ノイズあり）", "同定モデル", "Location", "southwest");
grid(ax1, "on");

ax2 = nexttile(tl);
plot(ax2, t, info.Residual * 1000);
ylabel(ax2, "残差 [mV]");
xlabel(ax2, "時間 [s]");
grid(ax2, "on");

title(tl, sprintf("HPPC試験データからのパラメータ同定（残差RMSE %.2f mV）", info.Rmse * 1000));

root = currentProject().RootFolder;
exportgraphics(fig, fullfile(root, "docs", "images", "param_identification.png"), "Resolution", 150);
close(fig);

% 同定結果の一覧
names = ["R0Ref" "R1" "C1" "R2" "C2"];
trueVal = arrayfun(@(f) trueParams.(f), names).';
estVal  = arrayfun(@(f) prm.(f), names).';
disp(table(names.', trueVal, estVal, 100 * (estVal - trueVal) ./ trueVal, ...
    VariableNames=["Param" "True" "Estimated" "ErrorPct"]))
