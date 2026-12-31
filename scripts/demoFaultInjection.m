%DEMOFAULTINJECTION 故障注入による、診断とフェイルセーフの効果（README用の図を出力）
%   20秒に故障を注入し、診断がある場合（SafetySystem）と、ない場合
%   （ProtectionModel だけ）で、コンタクタが開くかを比べる。

t = (0:600).' * bms.defaultCellParams().Ts;
current = 1 + 3 * (mod(t, 10) >= 5);              % 1 A と 4 A を5秒ごとに切り替え
s = bms.simulateMeasurement(current, 25 * ones(size(t)));

load_system("SafetySystem");
load_system("ProtectionModel");

kinds = ["loss"; "open"; "stuck"];
codeWithout  = zeros(3, 1);
codeWith     = zeros(3, 1);
tripTimeS    = NaN(3, 1);
contactors   = zeros(numel(t), 3);
for k = 1:3
    faulty = bms.injectFault(s, kinds(k), 20);

    % 診断なし: 受信できない間は、最後の値を使い続ける
    used = bms.simulateDiagnostics(faulty);
    in = Simulink.SimulationInput("ProtectionModel");
    in = in.setModelParameter("StopTime", num2str(t(end)));
    in = in.setExternalInput([t, faulty.Voltage, used.Current, used.TempC, zeros(numel(t), 2)]);
    simOut = sim(in);
    codeWithout(k) = simOut.yout{3}.Values.Data(end);

    % 診断あり
    out = runSafetySystem(faulty);
    codeWith(k) = out.FaultCode(end);
    contactors(:, k) = out.Contactor;
    tripIndex = find(out.Contactor == 0, 1);
    if ~isempty(tripIndex)
        tripTimeS(k) = t(tripIndex);
    end
end
disp(table(kinds, codeWithout, codeWith, tripTimeS));

fig = figure("Visible", "off", "Position", [100 100 800 700]);
tl = tiledlayout(fig, 4, 1);
ax = nexttile(tl);
plot(ax, t, current, "LineWidth", 1.2);
ylabel(ax, "電流 [A]");
ylim(ax, [0 5]);
title(ax, "実際の電流");
grid(ax, "on");
titles = ["通信途絶" "電圧センサーの断線" "電圧センサーの固着"];
for k = 1:3
    ax = nexttile(tl);
    stairs(ax, t, contactors(:, k), "LineWidth", 1.8);
    xline(ax, 20, ":");
    ylim(ax, [-0.2 1.2]);
    yticks(ax, [0 1]);
    yticklabels(ax, ["開" "閉"]);
    title(ax, sprintf("%s：%.1f 秒で遮断", titles(k), tripTimeS(k)));
    grid(ax, "on");
end
xlabel(ax, "時間 [s]");
title(tl, "故障注入（20秒）に対するコンタクタの動作");

root = currentProject().RootFolder;
exportgraphics(fig, fullfile(root, "docs", "images", "fault_injection.png"), "Resolution", 150);
close(fig);
close_system("SafetySystem", 0);
close_system("ProtectionModel", 0);
