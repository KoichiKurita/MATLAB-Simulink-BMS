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
        "SampleTime", ts, "Position", [40 115 70 129]);
    add_block("simulink/Sources/In1", mdl + "/Temperature", ...
        "SampleTime", ts, "Position", [40 155 70 169]);

    % 状態保持（フィードバック）
    add_block("simulink/Discrete/Unit Delay", mdl + "/State", ...
        "InitialCondition", "[0.9; 0; 0]", "SampleTime", ts, ...
        "Orientation", "left", "Position", [220 20 260 50]);

    % セルダイナミクス（m関数を呼び出す）
    fcnPath = mdl + "/CellDynamics";
    add_block("simulink/User-Defined Functions/MATLAB Function", fcnPath, ...
        "Position", [180 90 300 180]);
    chart = find(sfroot, "-isa", "Stateflow.EMChart", "Path", char(fcnPath));
    chart.Script = strjoin([
        "function [xNext, vT, soc] = fcn(x, current, tempC)"
        "prm = bms.defaultCellParams();"
        "[xNext, vT] = bms.cellModelStep(x, current, tempC, prm);"
        "soc = x(1);"
        ], newline);
    setDataSize(chart, "x", "[3 1]");
    setDataSize(chart, "xNext", "[3 1]");

    % 出力
    add_block("simulink/Sinks/Out1", mdl + "/Voltage", "Position", [400 120 430 134]);
    add_block("simulink/Sinks/Out1", mdl + "/SOC", "Position", [400 150 430 164]);

    % 結線
    add_line(mdl, "State/1",        "CellDynamics/1", "autorouting", "on");
    add_line(mdl, "Current/1",      "CellDynamics/2", "autorouting", "on");
    add_line(mdl, "Temperature/1",  "CellDynamics/3", "autorouting", "on");
    add_line(mdl, "CellDynamics/1", "State/1",        "autorouting", "on");
    add_line(mdl, "CellDynamics/2", "Voltage/1",      "autorouting", "on");
    add_line(mdl, "CellDynamics/3", "SOC/1",          "autorouting", "on");

    if opts.Save
        root = currentProject().RootFolder;
        save_system(mdl, fullfile(root, "models", mdl + ".slx"));
    end
end

function setDataSize(chart, name, sz)
    d = find(chart, "-isa", "Stateflow.Data", "Name", name);
    d.Props.Array.Size = sz;
end
