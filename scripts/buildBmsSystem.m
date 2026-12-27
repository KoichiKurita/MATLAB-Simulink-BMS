function mdl = buildBmsSystem(opts)
%BUILDBMSSYSTEM プラントと推定器を統合したシステムモデル BmsSystem を生成する
%   CellModel（プラント）と SocEstimatorModel（推定器）をモデル参照で組み合わせ、
%   電圧センサーのノイズを加えた閉じた検証環境（MIL）を作る。
%
%   名前と値の引数:
%     Save       モデルを保存するか（既定: true）
%     NoiseStdV  電圧センサーノイズの標準偏差 [V]（既定: 0.005）
%     NoiseSeed  ノイズの乱数シード（既定: 0、再現性のため固定）

    arguments
        opts.Save      (1,1) logical = true
        opts.NoiseStdV (1,1) double {mustBeNonnegative} = 0.005
        opts.NoiseSeed (1,1) double {mustBeInteger, mustBeNonnegative} = 0
    end

    mdl = "BmsSystem";
    prm = bms.defaultCellParams();
    ts  = num2str(prm.Ts);

    % 参照先モデルがなければ先に生成
    if ~exist("CellModel", "file")
        buildCellModel();
    end
    if ~exist("SocEstimatorModel", "file")
        buildSocEstimatorModel();
    end

    if bdIsLoaded(mdl)
        close_system(mdl, 0);
    end
    new_system(mdl);
    set_param(mdl, "Description", "BMS統合モデル：プラント＋センサー＋SOC推定（Issue #5）");
    set_param(mdl, "SolverType", "Fixed-step", "Solver", "FixedStepDiscrete", ...
        "FixedStep", ts, "StopTime", "1000", ...
        "SaveOutput", "on", "SaveFormat", "Dataset");

    % 入力（走行パターン）
    add_block("simulink/Sources/In1", mdl + "/Current", "SampleTime", ts, ...
        "Interpolate", "off", "Position", [40 143 70 157]);
    add_block("simulink/Sources/In1", mdl + "/Temperature", "SampleTime", ts, ...
        "Interpolate", "off", "Position", [40 203 70 217]);

    % プラント（モデル参照）
    add_block("simulink/Ports & Subsystems/Model", mdl + "/Plant", ...
        "ModelName", "CellModel", "Position", [160 120 300 240]);

    % 電圧センサー（真値＋ガウスノイズ）
    add_block("simulink/Sources/Random Number", mdl + "/VoltageNoise", ...
        "Mean", "0", "Variance", num2str(opts.NoiseStdV^2), ...
        "Seed", num2str(opts.NoiseSeed), "SampleTime", ts, ...
        "Position", [320 10 350 40]);
    add_block("simulink/Math Operations/Sum", mdl + "/VoltageSensor", ...
        "IconShape", "rectangular", "Inputs", "++", "Position", [380 120 410 160]);

    % 推定器（モデル参照）
    add_block("simulink/Ports & Subsystems/Model", mdl + "/Estimator", ...
        "ModelName", "SocEstimatorModel", "Position", [480 50 620 230]);

    % 出力（作成順がポート番号になる）
    add_block("simulink/Sinks/Out1", mdl + "/SocTrue",     "Position", [700 273 730 287]);
    add_block("simulink/Sinks/Out1", mdl + "/SocEst",      "Position", [700 88 730 102]);
    add_block("simulink/Sinks/Out1", mdl + "/SocStd",      "Position", [700 178 730 192]);
    add_block("simulink/Sinks/Out1", mdl + "/VoltageMeas", "Position", [700 13 730 27]);

    % ブロック内のプレビューは端子名と重なるため非表示にする
    set_param(mdl + "/Plant",     "ContentPreviewEnabled", "off");
    set_param(mdl + "/Estimator", "ContentPreviewEnabled", "off");
    set_param(mdl + "/Plant",     "SimulationMode", "Normal");
    set_param(mdl + "/Estimator", "SimulationMode", "Normal");

    % 結線
    add_line(mdl, "Current/1",       "Plant/1",         "autorouting", "on");
    add_line(mdl, "Temperature/1",   "Plant/2",         "autorouting", "on");
    add_line(mdl, "Current/1",       "Estimator/1",     "autorouting", "on");
    % Plant のブロック名を避けて、下側を通す
    ports = get_param(mdl + "/Estimator", "PortHandles");
    p = get_param(ports.Inport(3), "Position");
    add_line(mdl, [130 210; 130 270; 450 270; 450 p(2); p]);
    add_line(mdl, "VoltageNoise/1",  "VoltageSensor/1", "autorouting", "on");
    add_line(mdl, "Plant/1",         "VoltageSensor/2", "autorouting", "on");
    add_line(mdl, "VoltageSensor/1", "Estimator/2",     "autorouting", "on");
    add_line(mdl, "VoltageSensor/1", "VoltageMeas/1",   "autorouting", "on");
    add_line(mdl, "Plant/2",         "SocTrue/1",       "autorouting", "on");
    add_line(mdl, "Estimator/1",     "SocEst/1",        "autorouting", "on");
    add_line(mdl, "Estimator/2",     "SocStd/1",        "autorouting", "on");

    addModelDescription(mdl, "セル電流 [A]、セル温度 [degC]", ...
        "プラント、電圧センサー、SOC推定を統合したMIL環境", ...
        "SOC真値、SOC推定値、推定の標準偏差、電圧測定値 [V]", [40 320]);

    if opts.Save
        root = currentProject().RootFolder;
        save_system(mdl, fullfile(root, "models", mdl + ".slx"));
    end
end
