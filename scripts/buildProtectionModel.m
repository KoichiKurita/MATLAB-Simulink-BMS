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

    % 入力（位置は、接続先のポートに合わせて後で決める）
    inputs = ["CellVoltage" "Current" "Temperature" "DiagCode" "ResetRequest"];
    for k = 1:numel(inputs)
        add_block("simulink/Sources/In1", mdl + "/" + inputs(k), "SampleTime", ts, ...
            "Interpolate", "off");
    end

    % しきい値判定（m関数を呼び出す）
    addMatlabFunctionBlock(mdl + "/Thresholds", [
        "function [isWarn, isFault, faultCode] = fcn(vCell, current, tempC, diagCode)"
        "pp = bms.defaultProtectionParams();"
        "[isWarn, isFault, faultCode] = bms.evaluateProtection(vCell, current, tempC, pp);"
        "[isWarn, isFault, faultCode] = bms.addDiagnosticFault(isWarn, isFault, faultCode, diagCode);"
        ], struct(), [150 100 290 370]);

    % 状態遷移（Stateflow）
    chartPath = mdl + "/ProtectionLogic";
    add_block("sflib/Chart", chartPath, "Position", [400 100 580 460]);
    set_param(chartPath, "ContentPreviewEnabled", "off");
    chart = find(sfroot, "-isa", "Stateflow.Chart", "Path", char(chartPath));
    chart.ActionLanguage = "MATLAB";

    % データ（作成順がポート番号になる）
    addChartData(chart, "isWarn",       "Input");
    addChartData(chart, "isFault",      "Input");
    addChartData(chart, "faultCode",    "Input");
    addChartData(chart, "resetRequest", "Input");
    addChartData(chart, "contactor",    "Output", "double");
    addChartData(chart, "bmsState",     "Output", "double");
    addChartData(chart, "latchedFault", "Output", "double");

    % 名前付き定数（チャート内に数値を直接書かない：jc_0702）
    addChartConstant(chart, "STATE_NORMAL",     0);
    addChartConstant(chart, "STATE_WARNING",    1);
    addChartConstant(chart, "STATE_FAULT",      2);
    addChartConstant(chart, "CONTACTOR_OPEN",   0);
    addChartConstant(chart, "CONTACTOR_CLOSED", 1);
    addChartConstant(chart, "NO_FAULT",         0);
    addChartConstant(chart, "RESET_THRESHOLD",  0.5);
    addChartConstant(chart, "WARN_DEBOUNCE_S",  pp.WarnDebounceS);
    addChartConstant(chart, "FAULT_DEBOUNCE_S", pp.FaultDebounceS);
    addChartConstant(chart, "WARN_CLEAR_S",     pp.WarnClearS);

    % 状態（遷移線を縦横にそろえるため、Fault を横長にする：db_0129）
    sNormal  = addState(chart, "Normal", ["contactor = CONTACTOR_CLOSED;" ...
        "bmsState = STATE_NORMAL;" "latchedFault = NO_FAULT;"], [260 60 200 100]);
    sWarning = addState(chart, "Warning", ["contactor = CONTACTOR_CLOSED;" ...
        "bmsState = STATE_WARNING;"], [780 60 200 100]);
    sFault   = addState(chart, "Fault", ["contactor = CONTACTOR_OPEN;" ...
        "bmsState = STATE_FAULT;" "latchedFault = faultCode;"], [260 330 720 100]);

    % 既定の遷移
    dt = Stateflow.Transition(chart);
    dt.Destination = sNormal;
    dt.DestinationOClock = 0;
    tip = dt.DestinationEndpoint;
    dt.SourceEndpoint = tip - [0 30];
    dt.MidPoint = tip - [0 15];

    % 遷移（同じ遷移元からは作成順に評価される：異常を警告より先に判定する）
    % 最後の2つの引数は、線の始点と終点の座標
    toFault = "[duration(isFault) >= FAULT_DEBOUNCE_S]";
    addTransition(chart, sNormal,  sFault,   toFault, [420 160], [420 330]);
    addTransition(chart, sNormal,  sWarning, "[duration(isWarn) >= WARN_DEBOUNCE_S]", [460 85], [780 85]);
    addTransition(chart, sWarning, sFault,   toFault, [880 160], [880 330]);
    addTransition(chart, sWarning, sNormal,  "[duration(~isWarn) >= WARN_CLEAR_S]", [780 135], [460 135]);
    addTransition(chart, sFault,   sNormal,  "[resetRequest > RESET_THRESHOLD && ~isWarn]", [320 330], [320 160]);

    % 出力
    outputs = ["Contactor" "BmsState" "FaultCode"];
    for k = 1:numel(outputs)
        add_block("simulink/Sinks/Out1", mdl + "/" + outputs(k));
    end

    % 信号線がまっすぐになるように、端子を接続先のポートの高さにそろえる
    for k = 1:4
        alignPort(mdl, inputs(k), 40, portY(mdl, "Thresholds", "Inport", k));
    end
    alignPort(mdl, inputs(5), 40, portY(mdl, "ProtectionLogic", "Inport", 4));
    for k = 1:numel(outputs)
        alignPort(mdl, outputs(k), 660, portY(mdl, "ProtectionLogic", "Outport", k));
    end

    % 結線
    add_line(mdl, "CellVoltage/1", "Thresholds/1", "autorouting", "on");
    add_line(mdl, "Current/1",     "Thresholds/2", "autorouting", "on");
    add_line(mdl, "Temperature/1", "Thresholds/3", "autorouting", "on");
    add_line(mdl, "DiagCode/1",    "Thresholds/4", "autorouting", "on");
    add_line(mdl, "Thresholds/1",  "ProtectionLogic/1", "autorouting", "on");
    add_line(mdl, "Thresholds/2",  "ProtectionLogic/2", "autorouting", "on");
    add_line(mdl, "Thresholds/3",  "ProtectionLogic/3", "autorouting", "on");
    add_line(mdl, "ResetRequest/1", "ProtectionLogic/4", "autorouting", "on");
    for k = 1:numel(outputs)
        add_line(mdl, "ProtectionLogic/" + k, outputs(k) + "/1", "autorouting", "on");
    end

    addModelDescription(mdl, "セル電圧 [V]、セル電流 [A]、セル温度 [degC]、診断結果、リセット要求", ...
        "しきい値判定と状態遷移による保護制御", "コンタクタ指令、BMS状態、異常コード", [40 510]);

    if opts.Save
        root = currentProject().RootFolder;
        save_system(mdl, fullfile(root, "models", mdl + ".slx"));
    end
end

function y = portY(mdl, block, kind, idx)
    handles = get_param(mdl + "/" + block, "PortHandles");
    position = get_param(handles.(kind)(idx), "Position");
    y = position(2);
end

function alignPort(mdl, name, x, y)
    set_param(mdl + "/" + name, "Position", [x, y - 7, x + 30, y + 7]);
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

function addChartConstant(chart, name, value)
    d = Stateflow.Data(chart);
    d.Name = name;
    d.Scope = "Constant";
    d.DataType = "double";
    d.Props.InitialValue = char(string(value));
end

function t = addTransition(chart, src, dst, label, from, to)
    t = Stateflow.Transition(chart);
    t.Source = src;
    t.Destination = dst;
    t.LabelString = label;
    t.DestinationOClock = toClock(dst, to);
    t.SourceOClock = toClock(src, from);
    t.MidPoint = (t.SourceEndpoint + t.DestinationEndpoint) / 2;   % 実際の両端から計算し、線の曲がりを防ぐ

    % ラベルは始点のそばに置く（jc_0770）
    sz = t.LabelPosition(3:4);
    dirXY = sign(to - from);
    if dirXY(1) > 0          % 右向き：線の上
        xy = from + [8, -4 - sz(2)];
    elseif dirXY(1) < 0      % 左向き：線の下
        xy = from + [-8 - sz(1), 4];
    elseif dirXY(2) > 0      % 下向き：線の右
        xy = from + [8, 8];
    else                     % 上向き：線の左
        xy = from + [-8 - sz(1), -8 - sz(2)];
    end
    t.LabelPosition = [xy, sz];
end

function c = toClock(state, pt)
    % 状態の辺の上の座標を、OClock（時計の文字盤の位置）に変換する
    half = state.Position(3:4) / 2;
    d = (pt - (state.Position(1:2) + half)) ./ half;
    if d(2) <= -1
        c = mod(1.5 * d(1), 12);   % 上辺
    elseif d(2) >= 1
        c = 6 - 1.5 * d(1);        % 下辺
    elseif d(1) >= 1
        c = 3 + 1.5 * d(2);        % 右辺
    else
        c = 9 - 1.5 * d(2);        % 左辺
    end
end
