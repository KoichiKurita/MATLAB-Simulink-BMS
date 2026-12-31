function buildSafetyModels()
%BUILDSAFETYMODELS 故障診断とフェイルセーフの2モデルを生成し、models/ に保存する
%   SensorDiagnostics  通信途絶・断線・固着の診断モデル
%   SafetySystem       診断と保護制御（ProtectionModel）を組み合わせた統合モデル
%
%   ProtectionModel を先に生成しておくこと（buildProtectionModel）。

    buildDiagnostics();
    buildSystem();
end

function buildDiagnostics()
    mdl = "SensorDiagnostics";
    ts = newModel(mdl, "センサー・通信の故障診断モデル（Issue #17）");
    dp = bms.defaultDiagnosticParams();
    assignin(get_param(mdl, "ModelWorkspace"), "DiagInitState", dp.InitialState);

    addInport(mdl, "CellVoltage",   180, ts);
    addInport(mdl, "Current",       220, ts);
    addInport(mdl, "Temperature",   260, ts);
    addInport(mdl, "FrameAccepted", 300, ts);
    add_block("simulink/Discrete/Unit Delay", mdl + "/DiagState", ...
        "InitialCondition", "DiagInitState", "SampleTime", ts, ...
        "Orientation", "left", "Position", [260 30 300 60]);
    addMatlabFunctionBlock(mdl + "/Diagnosis", [
        "function [xNext, vOut, currentUsed, tempUsed, diagCode] = fcn(x, vCell, current, tempC, frameOk)"
        "dp = bms.defaultDiagnosticParams();"
        "prm = bms.defaultCellParams();"
        "[xNext, currentUsed, tempUsed, diagCode] = " ...
            + "bms.diagnoseSensors(x, vCell, current, tempC, frameOk, dp, prm.Ts);"
        "vOut = vCell;"
        ], struct("x", "[6 1]", "xNext", "[6 1]"), [200 120 360 320]);
    addOutport(mdl, "VoltageUsed",     460, 180);
    addOutport(mdl, "CurrentUsed",     460, 220);
    addOutport(mdl, "TemperatureUsed", 460, 260);
    addOutport(mdl, "DiagCode",        460, 300);

    connect(mdl, ["DiagState/1" "Diagnosis/1"; "CellVoltage/1" "Diagnosis/2"
        "Current/1" "Diagnosis/3"; "Temperature/1" "Diagnosis/4"
        "FrameAccepted/1" "Diagnosis/5"; "Diagnosis/1" "DiagState/1"
        "Diagnosis/2" "VoltageUsed/1"; "Diagnosis/3" "CurrentUsed/1"
        "Diagnosis/4" "TemperatureUsed/1"; "Diagnosis/5" "DiagCode/1"]);

    addModelDescription(mdl, "セル電圧 [V]、受信した電流 [A]と温度 [degC]、フレームの認証結果", ...
        "通信途絶・断線・固着の診断と、受信値の保持", ...
        "保護に使う電圧 [V]・電流 [A]・温度 [degC]、診断結果", [40 360]);
    saveModel(mdl);
end

function buildSystem()
    mdl = "SafetySystem";
    ts = newModel(mdl, "故障診断と保護制御の統合モデル（Issue #17）");

    addInport(mdl, "CellVoltage",   130, ts);
    addInport(mdl, "Current",       190, ts);
    addInport(mdl, "Temperature",   250, ts);
    addInport(mdl, "FrameAccepted", 310, ts);
    addInport(mdl, "ResetRequest",  370, ts);
    addModelRef(mdl, "Diagnostics", "SensorDiagnostics", [180 100 340 340]);
    addModelRef(mdl, "Protection",  "ProtectionModel",   [460 100 620 400]);
    addOutport(mdl, "Contactor", 720, 150);
    addOutport(mdl, "BmsState",  720, 250);
    addOutport(mdl, "FaultCode", 720, 350);

    connect(mdl, ["CellVoltage/1" "Diagnostics/1"; "Current/1" "Diagnostics/2"
        "Temperature/1" "Diagnostics/3"; "FrameAccepted/1" "Diagnostics/4"
        "Diagnostics/1" "Protection/1"; "Diagnostics/2" "Protection/2"
        "Diagnostics/3" "Protection/3"; "Diagnostics/4" "Protection/4"
        "ResetRequest/1" "Protection/5"; "Protection/1" "Contactor/1"
        "Protection/2" "BmsState/1"; "Protection/3" "FaultCode/1"]);

    addModelDescription(mdl, ...
        "セル電圧 [V]、受信した電流 [A]と温度 [degC]、フレームの認証結果、リセット要求", ...
        "故障診断と保護制御を組み合わせ、故障時にコンタクタを開く", ...
        "コンタクタ指令、BMS状態、異常コード", [40 440]);
    saveModel(mdl);
end

function ts = newModel(mdl, description)
    ts = num2str(bms.defaultCellParams().Ts);
    if bdIsLoaded(mdl)
        close_system(mdl, 0);
    end
    new_system(mdl);
    set_param(mdl, "Description", description, "SolverType", "Fixed-step", ...
        "Solver", "FixedStepDiscrete", "FixedStep", ts, "StopTime", "60", ...
        "SaveOutput", "on", "SaveFormat", "Dataset");
end

function saveModel(mdl)
    save_system(mdl, fullfile(currentProject().RootFolder, "models", mdl + ".slx"));
end

function addInport(mdl, name, y, ts)
    add_block("simulink/Sources/In1", mdl + "/" + name, "SampleTime", ts, ...
        "Interpolate", "off", "Position", [40, y - 7, 70, y + 7]);
end

function addOutport(mdl, name, x, y)
    add_block("simulink/Sinks/Out1", mdl + "/" + name, "Position", [x, y - 7, x + 30, y + 7]);
end

function addModelRef(mdl, name, refModel, position)
    add_block("simulink/Ports & Subsystems/Model", mdl + "/" + name, ...
        "ModelName", refModel, "SimulationMode", "Normal", "Position", position);
    set_param(mdl + "/" + name, "ContentPreviewEnabled", "off");
end

function connect(mdl, pairs)
    for k = 1:size(pairs, 1)
        add_line(mdl, pairs(k, 1), pairs(k, 2), "autorouting", "on");
    end
end
