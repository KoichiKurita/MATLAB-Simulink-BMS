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
        "Interpolate", "off", "Position", [40 100 70 114]);
    add_block("simulink/Sources/In1", mdl + "/Temperature", "SampleTime", ts, ...
        "Interpolate", "off", "Position", [40 200 70 214]);

    % プラント（モデル参照）
    add_block("simulink/Ports & Subsystems/Model", mdl + "/Plant", ...
        "ModelName", "CellModel", "Position", [150 90 270 220]);

    % 電圧センサー（真値＋ガウスノイズ）
    add_block("simulink/Sources/Random Number", mdl + "/VoltageNoise", ...
        "Mean", "0", "Variance", num2str(opts.NoiseStdV^2), ...
        "Seed", num2str(opts.NoiseSeed), "SampleTime", ts, ...
        "Position", [300 20 330 50]);
    add_block("simulink/Math Operations/Sum", mdl + "/VoltageSensor", ...
        "Inputs", "++", "Position", [360 100 380 120]);

    % 推定器（モデル参照）
    add_block("simulink/Ports & Subsystems/Model", mdl + "/Estimator", ...
        "ModelName", "SocEstimatorModel", "Position", [450 90 570 220]);

    % 出力（作成順がポート番号になる）
    add_block("simulink/Sinks/Out1", mdl + "/SocTrue",     "Position", [650 240 680 254]);
    add_block("simulink/Sinks/Out1", mdl + "/SocEst",      "Position", [650 110 680 124]);
    add_block("simulink/Sinks/Out1", mdl + "/SocStd",      "Position", [650 180 680 194]);
    add_block("simulink/Sinks/Out1", mdl + "/VoltageMeas", "Position", [650 40 680 54]);

    % 結線
    add_line(mdl, "Current/1",       "Plant/1",         "autorouting", "on");
    add_line(mdl, "Temperature/1",   "Plant/2",         "autorouting", "on");
    add_line(mdl, "Current/1",       "Estimator/1",     "autorouting", "on");
    add_line(mdl, "Temperature/1",   "Estimator/3",     "autorouting", "on");
    add_line(mdl, "Plant/1",         "VoltageSensor/1", "autorouting", "on");
    add_line(mdl, "VoltageNoise/1",  "VoltageSensor/2", "autorouting", "on");
    add_line(mdl, "VoltageSensor/1", "Estimator/2",     "autorouting", "on");
    add_line(mdl, "VoltageSensor/1", "VoltageMeas/1",   "autorouting", "on");
    add_line(mdl, "Plant/2",         "SocTrue/1",       "autorouting", "on");
    add_line(mdl, "Estimator/1",     "SocEst/1",        "autorouting", "on");
    add_line(mdl, "Estimator/2",     "SocStd/1",        "autorouting", "on");

    if opts.Save
        root = currentProject().RootFolder;
        save_system(mdl, fullfile(root, "models", mdl + ".slx"));
    end
end
