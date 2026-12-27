function mdl = buildCellModel(opts)
%BUILDCELLMODEL Simulinkモデル CellModel をスクリプトで生成する
%   buildCellModel() は models/CellModel.slx を作成（上書き）する。
%   モデル構造をコードで管理し、差分レビューと再現性を確保する。

    arguments
        opts.Save (1,1) logical = true
    end

    mdl = "CellModel";
    prm = bms.defaultCellParams();
    ts  = num2str(prm.Ts);

    if bdIsLoaded(mdl)
        close_system(mdl, 0);
    end
    new_system(mdl);
    set_param(mdl, "Description", "2RC等価回路リチウムイオンセルモデル（Issue #2）");

    % ソルバー設定（固定ステップ・離散）
    set_param(mdl, "SolverType", "Fixed-step", "Solver", "FixedStepDiscrete", ...
        "FixedStep", ts, "StopTime", "100", ...
        "SaveOutput", "on", "SaveFormat", "Dataset");

    % 入力
    add_block("simulink/Sources/In1", mdl + "/Current", ...
        "SampleTime", ts, "Position", [40 143 70 157]);
    add_block("simulink/Sources/In1", mdl + "/Temperature", ...
        "SampleTime", ts, "Position", [40 183 70 197]);
    assignin(get_param(mdl, "ModelWorkspace"), "CellInitState", [0.9; 0; 0]);

    % 状態保持（フィードバック）
    add_block("simulink/Discrete/Unit Delay", mdl + "/State", ...
        "InitialCondition", "CellInitState", "SampleTime", ts, ...
        "Orientation", "left", "Position", [230 20 270 50]);

    % セルダイナミクス（m関数を呼び出す）
    addMatlabFunctionBlock(mdl + "/CellDynamics", [
        "function [xNext, vT, soc] = fcn(x, current, tempC)"
        "prm = bms.defaultCellParams();"
        "[xNext, vT] = bms.cellModelStep(x, current, tempC, prm);"
        "soc = x(1);"
        ], struct("x", "[3 1]", "xNext", "[3 1]"), [180 90 320 210]);

    % 出力
    add_block("simulink/Sinks/Out1", mdl + "/Voltage", "Position", [400 143 430 157]);
    add_block("simulink/Sinks/Out1", mdl + "/SOC", "Position", [400 183 430 197]);

    % 結線
    add_line(mdl, "State/1",        "CellDynamics/1", "autorouting", "on");
    add_line(mdl, "Current/1",      "CellDynamics/2", "autorouting", "on");
    add_line(mdl, "Temperature/1",  "CellDynamics/3", "autorouting", "on");
    add_line(mdl, "CellDynamics/1", "State/1",        "autorouting", "on");
    add_line(mdl, "CellDynamics/2", "Voltage/1",      "autorouting", "on");
    add_line(mdl, "CellDynamics/3", "SOC/1",          "autorouting", "on");

    addModelDescription(mdl, "セル電流 [A]（放電が正）、セル温度 [degC]", ...
        "2RC等価回路によるリチウムイオンセルモデル", "端子電圧 [V]、SOC [-]", [40 250]);

    if opts.Save
        root = currentProject().RootFolder;
        save_system(mdl, fullfile(root, "models", mdl + ".slx"));
    end
end
