function mdl = buildProtectionModel(opts)
%BUILDPROTECTIONMODEL 保護制御モデル ProtectionModel を生成する
%   buildProtectionModel() は models/ProtectionModel.slx を作成（上書き）する。
%   しきい値判定は bms.evaluateProtection（m関数）、状態遷移（デバウンス・
%   ラッチ・警告解除）は Stateflow チャートで実装する。

    arguments
        opts.Save (1,1) logical = true
    end

    mdl = "ProtectionModel";
    prm = bms.defaultCellParams();
    pp  = bms.defaultProtectionParams();
    ts  = num2str(prm.Ts);

    if bdIsLoaded(mdl)
        close_system(mdl, 0);
    end
    new_system(mdl);
    set_param(mdl, "Description", "保護制御モデル：しきい値判定＋Stateflow状態遷移（Issue #7）");
    set_param(mdl, "SolverType", "Fixed-step", "Solver", "FixedStepDiscrete", ...
        "FixedStep", ts, "StopTime", "10", ...
        "SaveOutput", "on", "SaveFormat", "Dataset");

    % 入力
    inputs = ["CellVoltage" "Current" "Temperature" "Reset"];
    for k = 1:numel(inputs)
        add_block("simulink/Sources/In1", mdl + "/" + inputs(k), "SampleTime", ts, ...
            "Interpolate", "off", "Position", [40, 60 + 50*k, 70, 74 + 50*k]);
    end

    % しきい値判定（m関数を呼び出す）
    addMatlabFunctionBlock(mdl + "/Thresholds", [
        "function [isWarn, isFault, faultCode] = fcn(vCell, current, tempC)"
        "pp = bms.defaultProtectionParams();"
        "[isWarn, isFault, faultCode] = bms.evaluateProtection(vCell, current, tempC, pp);"
        ], struct(), [150 100 290 210]);

    % 状態遷移（Stateflow）
    chartPath = mdl + "/ProtectionLogic";
    add_block("sflib/Chart", chartPath, "Position", [380 100 540 260]);
    chart = find(sfroot, "-isa", "Stateflow.Chart", "Path", char(chartPath));
    chart.ActionLanguage = "MATLAB";

    % データ（作成順がポート番号になる）
    addChartData(chart, "isWarn",       "Input");
    addChartData(chart, "isFault",      "Input");
    addChartData(chart, "faultCode",    "Input");
    addChartData(chart, "reset",        "Input");
    addChartData(chart, "contactor",    "Output", "double");
    addChartData(chart, "bmsState",     "Output", "double");
    addChartData(chart, "latchedFault", "Output", "double");

    % 状態（bmsState: 0=Normal, 1=Warning, 2=Fault）
    sNormal  = addState(chart, "Normal", ...
        ["contactor = 1;" "bmsState = 0;" "latchedFault = 0;"], [50 50 140 80]);
    sWarning = addState(chart, "Warning", ...
        ["contactor = 1;" "bmsState = 1;"], [350 50 140 80]);
    sFault   = addState(chart, "Fault", ...
        ["contactor = 0;" "bmsState = 2;" "latchedFault = faultCode;"], [200 250 140 80]);

    % 既定の遷移
    dt = Stateflow.Transition(chart);
    dt.Destination = sNormal;
    dt.DestinationOClock = 0;
    x = sNormal.Position(1) + sNormal.Position(3) / 2;
    y = sNormal.Position(2) - 30;
    dt.SourceEndpoint = [x y];
    dt.MidPoint = [x y + 15];

    % 遷移（同じ遷移元からは作成順に評価される：異常を警告より先に判定する）
    fault = sprintf("[duration(isFault) >= %g]", pp.FaultDebounceS);
    addTransition(chart, sNormal,  sFault,   fault, 6, 9);
    addTransition(chart, sNormal,  sWarning, sprintf("[duration(isWarn) >= %g]", pp.WarnDebounceS), 2, 10);
    addTransition(chart, sWarning, sFault,   fault, 6, 3);
    addTransition(chart, sWarning, sNormal,  sprintf("[duration(~isWarn) >= %g]", pp.WarnClearS), 8, 4);
    addTransition(chart, sFault,   sNormal,  "[reset > 0.5 && ~isWarn]", 12, 6);

    % 出力
    outputs = ["Contactor" "BmsState" "FaultCode"];
    for k = 1:numel(outputs)
        add_block("simulink/Sinks/Out1", mdl + "/" + outputs(k), ...
            "Position", [620, 100 + 50*k, 650, 114 + 50*k]);
    end

    % 結線
    add_line(mdl, "CellVoltage/1", "Thresholds/1", "autorouting", "on");
    add_line(mdl, "Current/1",     "Thresholds/2", "autorouting", "on");
    add_line(mdl, "Temperature/1", "Thresholds/3", "autorouting", "on");
    add_line(mdl, "Thresholds/1",  "ProtectionLogic/1", "autorouting", "on");
    add_line(mdl, "Thresholds/2",  "ProtectionLogic/2", "autorouting", "on");
    add_line(mdl, "Thresholds/3",  "ProtectionLogic/3", "autorouting", "on");
    add_line(mdl, "Reset/1",       "ProtectionLogic/4", "autorouting", "on");
    for k = 1:numel(outputs)
        add_line(mdl, "ProtectionLogic/" + k, outputs(k) + "/1", "autorouting", "on");
    end

    if opts.Save
        root = currentProject().RootFolder;
        save_system(mdl, fullfile(root, "models", mdl + ".slx"));
    end
end

function d = addChartData(chart, name, scope, dataType)
    arguments
        chart
        name     (1,1) string
        scope    (1,1) string
        dataType (1,1) string = ""
    end
    d = Stateflow.Data(chart);
    d.Name  = name;
    d.Scope = scope;
    if dataType ~= ""
        d.DataType = dataType;
    end
end

function s = addState(chart, name, entryLines, position)
    s = Stateflow.State(chart);
    s.LabelString = strjoin([name, "entry:", entryLines], newline);
    s.Position = position;
end

function t = addTransition(chart, src, dst, label, srcClock, dstClock)
    t = Stateflow.Transition(chart);
    t.Source = src;
    t.Destination = dst;
    t.LabelString = label;
    t.SourceOClock = srcClock;
    t.DestinationOClock = dstClock;
end
