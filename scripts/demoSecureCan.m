%DEMOSECURECAN CANへの攻撃に対する、メッセージ認証の効果（README用の図を出力）
%   1 A で放電中に20秒から攻撃を始め、30秒で実際の電流が過電流（8 A）になる。

n = 601;
time = (0:n-1).' * bms.defaultCellParams().Ts;
current = ones(n, 1);
current(time >= 30) = 8;
tempC = 25 * ones(n, 1);
limit = bms.defaultProtectionParams().OcFaultA;

attacks = ["spoof"; "tamper"; "replay"];
acceptedWithout = zeros(3, 1);
acceptedWith    = zeros(3, 1);
detectedWithout = false(3, 1);
detectedWith    = false(3, 1);
for k = 1:3
    without = bms.simulateSecureCan(current, tempC, ...
        Attack=attacks(k), AttackStart=20, Authenticate=false);
    with = bms.simulateSecureCan(current, tempC, Attack=attacks(k), AttackStart=20);
    acceptedWithout(k) = nnz(without.Accepted);
    acceptedWith(k)    = nnz(with.Accepted);
    detectedWithout(k) = any(without.Current > limit);
    detectedWith(k)    = any(with.Current > limit);
end
disp(table(attacks, acceptedWithout, acceptedWith, detectedWithout, detectedWith));

% 図は最後に計算した再送攻撃（replay）の結果
fig = figure("Visible", "off", "Position", [100 100 800 600]);
tl = tiledlayout(fig, 2, 1);
results = {without, with};
titles = ["認証なし：過電流を見逃す", "認証あり：過電流を検知できる"];
for k = 1:2
    ax = nexttile(tl);
    plot(ax, time, current, "k--", "LineWidth", 1.2);
    hold(ax, "on");
    plot(ax, time, results{k}.Current, "LineWidth", 1.8);
    yline(ax, limit, "r:", "過電流のしきい値", "LabelHorizontalAlignment", "left");
    xline(ax, 20, ":", "攻撃開始");
    hold(ax, "off");
    ylim(ax, [0 10]);
    ylabel(ax, "電流 [A]");
    title(ax, titles(k));
    legend(ax, "実際の電流", "BMSが使う電流", "Location", "southeast");
    grid(ax, "on");
end
xlabel(ax, "時間 [s]");
title(tl, "CANメッセージの再送攻撃と、メッセージ認証の効果");

root = currentProject().RootFolder;
exportgraphics(fig, fullfile(root, "docs", "images", "secure_can.png"), "Resolution", 150);
close(fig);
