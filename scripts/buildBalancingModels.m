function buildBalancingModels()
%BUILDBALANCINGMODELS セルバランス関連の3モデルを生成し、models/ に保存する
%   BalanceController  放電指令を決める制御モデル
%   PackModel          直列4セルのパックモデル（放電抵抗つき）
%   BalancingSystem    上の2つをモデル参照で組み合わせた閉ループモデル

    buildController();
    buildPack();
    buildSystem();
end

function buildController()
    mdl = "BalanceController";
    ts = newModel(mdl, "パッシブセルバランスの制御モデル（Issue #8）");

    addInport(mdl, "CellVoltages",  180, ts, "4");
    addInport(mdl, "PackCurrent",   220, ts, "1");
    addInport(mdl, "Temperature",   260, ts, "1");
    addInport(mdl, "BalanceEnable", 300, ts, "1");
    add_block("simulink/Discrete/Unit Delay", mdl + "/BleedState", ...
        "InitialCondition", "0", "SampleTime", ts, ...
        "Orientation", "left", "Position", [260 30 300 60]);
    addMatlabFunctionBlock(mdl + "/BalanceControl", [
        "function bleed = fcn(bleedPrev, vCells, current, tempC, enableReq)"
        "bp = bms.defaultBalanceParams();"
        "bleed = bms.balanceControl(vCells, bleedPrev, current, tempC, enableReq, bp);"
        ], struct("bleedPrev", "4", "vCells", "4", "bleed", "4"), [200 120 360 320]);
    addOutport(mdl, "BleedCommand", 460, 220);

    connect(mdl, ["BleedState/1" "BalanceControl/1"; "CellVoltages/1" "BalanceControl/2"
        "PackCurrent/1" "BalanceControl/3"; "Temperature/1" "BalanceControl/4"
        "BalanceEnable/1" "BalanceControl/5"; "BalanceControl/1" "BleedCommand/1"
        "BalanceControl/1" "BleedState/1"]);

    addModelDescription(mdl, "各セルの電圧 [V]、パック電流 [A]、温度 [degC]、バランス許可", ...
        "ヒステリシスつきのパッシブセルバランス制御", "各セルの放電指令（0または1）", [40 360]);
    saveModel(mdl);
end

function buildPack()
    mdl = "PackModel";
    ts = newModel(mdl, "直列4セルのパックモデル（Issue #8）");
    bp = bms.defaultBalanceParams();
    assignin(get_param(mdl, "ModelWorkspace"), "PackInitState", ...
        [bp.InitialSoc.'; zeros(2, numel(bp.InitialSoc))]);

    addInport(mdl, "PackCurrent",  210, ts, "1");
    addInport(mdl, "Temperature",  270, ts, "1");
    addInport(mdl, "BleedCommand", 330, ts, "4");
    add_block("simulink/Discrete/Unit Delay", mdl + "/PackState", ...
        "InitialCondition", "PackInitState", "SampleTime", ts, ...
        "Orientation", "left", "Position", [260 30 300 60]);
    addMatlabFunctionBlock(mdl + "/PackDynamics", [
        "function [xNext, vCells, socCells] = fcn(x, current, tempC, bleed)"
        "prm = bms.defaultCellParams();"
        "bp = bms.defaultBalanceParams();"
        "[xNext, vCells] = bms.packModelStep(x, current, tempC, bleed, prm, bp);"
        "socCells = x(1, :).';"
        ], struct("x", "[3 4]", "xNext", "[3 4]", "bleed", "4", ...
        "vCells", "4", "socCells", "4"), [200 120 360 360]);
    addOutport(mdl, "CellVoltages", 460, 240);
    addOutport(mdl, "CellSoc",      460, 320);

    connect(mdl, ["PackState/1" "PackDynamics/1"; "PackCurrent/1" "PackDynamics/2"
        "Temperature/1" "PackDynamics/3"; "BleedCommand/1" "PackDynamics/4"
        "PackDynamics/1" "PackState/1"; "PackDynamics/2" "CellVoltages/1"
        "PackDynamics/3" "CellSoc/1"]);

    addModelDescription(mdl, "パック電流 [A]、温度 [degC]、各セルの放電指令", ...
        "放電抵抗をもつ直列4セルのパックモデル", "各セルの電圧 [V]、各セルのSOC [-]", [40 400]);
    saveModel(mdl);
end

function buildSystem()
    mdl = "BalancingSystem";
    ts = newModel(mdl, "セルバランスの閉ループモデル（Issue #8）");

    addInport(mdl, "PackCurrent",   150, ts, "1");
    addInport(mdl, "Temperature",   210, ts, "1");
    addInport(mdl, "BalanceEnable", 345, ts, "1");
    addModelRef(mdl, "BatteryPack",  "PackModel",         [180 120 320 300]);
    addModelRef(mdl, "BalanceLogic", "BalanceController", [480 135 620 375]);
    add_block("simulink/Discrete/Unit Delay", mdl + "/BleedDelay", ...
        "InitialCondition", "0", "SampleTime", ts, ...
        "Orientation", "left", "Position", [380 405 420 435]);
    addOutport(mdl, "CellVoltages", 700, 60);
    addOutport(mdl, "CellSoc",      700, 100);
    addOutport(mdl, "BleedCommand", 700, 255);

    connect(mdl, ["PackCurrent/1" "BatteryPack/1"; "Temperature/1" "BatteryPack/2"
        "BatteryPack/1" "BalanceLogic/1"; "BalanceEnable/1" "BalanceLogic/4"
        "BalanceLogic/1" "BleedCommand/1"]);

    % ブロックやほかの線を避けるため、経路を指定する
    add_line(mdl, [120 150; 120 90; 450 90; 450 225; portXY(mdl, "BalanceLogic", "Inport", 2)]);
    add_line(mdl, [130 210; 130 325; 460 325; 460 285; portXY(mdl, "BalanceLogic", "Inport", 3)]);
    add_line(mdl, [420 165; 420 60; portXY(mdl, "CellVoltages", "Inport", 1)]);
    add_line(mdl, [portXY(mdl, "BatteryPack", "Outport", 2); 390 255; 390 100; ...
        portXY(mdl, "CellSoc", "Inport", 1)]);
    add_line(mdl, [650 255; 650 420; portXY(mdl, "BleedDelay", "Inport", 1)]);
    add_line(mdl, [portXY(mdl, "BleedDelay", "Outport", 1); 150 420; 150 270; ...
        portXY(mdl, "BatteryPack", "Inport", 3)]);

    addModelDescription(mdl, "パック電流 [A]、温度 [degC]、バランス許可", ...
        "パックとバランス制御を組み合わせた閉ループ環境", ...
        "各セルの電圧 [V]、各セルのSOC [-]、各セルの放電指令", [40 480]);
    saveModel(mdl);
end

function ts = newModel(mdl, description)
    ts = num2str(bms.defaultCellParams().Ts);
    if bdIsLoaded(mdl)
        close_system(mdl, 0);
    end
    new_system(mdl);
    set_param(mdl, "Description", description, "SolverType", "Fixed-step", ...
        "Solver", "FixedStepDiscrete", "FixedStep", ts, "StopTime", "1500", ...
        "SaveOutput", "on", "SaveFormat", "Dataset");
end

function saveModel(mdl)
    save_system(mdl, fullfile(currentProject().RootFolder, "models", mdl + ".slx"));
end

function addInport(mdl, name, y, ts, dims)
    add_block("simulink/Sources/In1", mdl + "/" + name, "SampleTime", ts, ...
        "Interpolate", "off", "PortDimensions", dims, "Position", [40, y - 7, 70, y + 7]);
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

function p = portXY(mdl, block, kind, idx)
    handles = get_param(mdl + "/" + block, "PortHandles");
    p = get_param(handles.(kind)(idx), "Position");
end
