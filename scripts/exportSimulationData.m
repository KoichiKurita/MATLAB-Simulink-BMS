function file = exportSimulationData()
%EXPORTSIMULATIONDATA ダッシュボード用のシミュレーション結果を simulation.json に出力する

    [summary, series] = runScenarios();
    summary.Properties.VariableNames = ...
        ["name" "maxErrorPct" "rmsePct" "within3Sigma" "endSocPct"];
    data.scenarios.summary = summary;
    data.scenarios.series  = series;

    robustness = compareEkfRobustness();
    robustness.Properties.VariableNames = ["initialSocPct" "beforePct" "afterPct"];
    data.robustness = robustness;

    data.balancing  = balancingData();
    data.protection = protectionData();

    file = writeDashboardJson("simulation", data);
end

function d = balancingData()
    n = 15001;   % 1500秒
    out = bms.simulateBalancing(zeros(n, 1), 25 * ones(n, 1), ones(n, 1));
    idx = 1:100:n;                                  % 10秒ごと
    spread = max(out.Soc, [], 2) - min(out.Soc, [], 2);
    d.time      = round(out.Time(idx), 1);
    d.socPct    = round(100 * out.Soc(idx, :), 4);  % 各行が時刻、各列がセル
    d.spreadPct = round(100 * spread(idx), 4);
end

function d = protectionData()
    % SOC 5% から 5 A で放電し、低電圧で遮断されるまでの動作
    mdl = "ProtectionModel";
    load_system(mdl);
    cleanup = onCleanup(@() close_system(mdl, 0));

    n = 1001;   % 100秒
    t = (0:n-1).' * 0.1;
    current = 5 * ones(n, 1);
    tempC = 25 * ones(n, 1);
    cellOut = bms.simulateCell(current, tempC, InitialState=[0.05; 0; 0]);

    in = Simulink.SimulationInput(mdl);
    in = in.setModelParameter("StopTime", num2str(t(end)));
    in = in.setExternalInput([t, cellOut.Voltage, current, tempC, zeros(n, 1)]);
    simOut = sim(in);
    contactor = simOut.yout{1}.Values.Data;
    state     = simOut.yout{2}.Values.Data;

    pp = bms.defaultProtectionParams();
    idx = 1:5:n;                                    % 0.5秒ごと
    d.time       = round(t(idx), 1);
    d.voltage    = round(cellOut.Voltage(idx), 4);
    d.contactor  = contactor(idx);
    d.state      = state(idx);                      % 0: 正常  1: 警告  2: 異常
    d.warnV      = pp.UvWarnV;
    d.faultV     = pp.UvFaultV;
    d.crossTimeS = round(t(find(cellOut.Voltage < pp.UvFaultV, 1)), 1);
    d.tripTimeS  = round(t(find(contactor == 0, 1)), 1);
end
