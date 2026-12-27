function mdl = buildSocEstimatorModel(opts)
%BUILDSOCESTIMATORMODEL EKFによるSOC推定モデル SocEstimatorModel を生成する
%   buildSocEstimatorModel() は models/SocEstimatorModel.slx を作成（上書き）する。
%   推定アルゴリズム本体は bms.ekfStep（m関数）をそのまま呼び出す。

    arguments
        opts.Save (1,1) logical = true
    end

    mdl = "SocEstimatorModel";
    prm = bms.defaultCellParams();
    ekf = bms.defaultEkfParams();
    ts  = num2str(prm.Ts);

    if bdIsLoaded(mdl)
        close_system(mdl, 0);
    end
    new_system(mdl);
    set_param(mdl, "Description", "EKFによるSOC推定モデル（Issue #5）");
    set_param(mdl, "SolverType", "Fixed-step", "Solver", "FixedStepDiscrete", ...
        "FixedStep", ts, "StopTime", "100", ...
        "SaveOutput", "on", "SaveFormat", "Dataset");

    % 入力
    add_block("simulink/Sources/In1", mdl + "/Current", "SampleTime", ts, ...
        "Interpolate", "off", "Position", [40 233 70 247]);
    add_block("simulink/Sources/In1", mdl + "/VoltageMeas", "SampleTime", ts, ...
        "Interpolate", "off", "Position", [40 273 70 287]);
    add_block("simulink/Sources/In1", mdl + "/Temperature", "SampleTime", ts, ...
        "Interpolate", "off", "Position", [40 313 70 327]);

    % 推定状態と誤差共分散の保持
    ws = get_param(mdl, "ModelWorkspace");
    assignin(ws, "EkfInitState", ekf.X0);
    assignin(ws, "EkfInitCov",   ekf.P0);
    add_block("simulink/Discrete/Unit Delay", mdl + "/StateX", ...
        "InitialCondition", "EkfInitState", "SampleTime", ts, ...
        "Orientation", "left", "Position", [260 20 300 50]);
    add_block("simulink/Discrete/Unit Delay", mdl + "/StateP", ...
        "InitialCondition", "EkfInitCov", "SampleTime", ts, ...
        "Orientation", "left", "Position", [260 80 300 110]);

    % EKF本体（m関数を呼び出す）
    addMatlabFunctionBlock(mdl + "/EKF", [
        "function [xNext, PNext, socEst, socStd] = fcn(x, P, current, vMeas, tempC)"
        "prm = bms.defaultCellParams();"
        "ekf = bms.defaultEkfParams();"
        "[xNext, PNext, socEst] = bms.ekfStep(x, P, current, vMeas, tempC, prm, ekf);"
        "socStd = sqrt(max(PNext(1, 1), 0));"
        ], struct("x", "[3 1]", "P", "[3 3]", "xNext", "[3 1]", "PNext", "[3 3]"), ...
        [200 140 360 340]);

    % 出力
    add_block("simulink/Sinks/Out1", mdl + "/SocEst", "Position", [460 258 490 272]);
    add_block("simulink/Sinks/Out1", mdl + "/SocStd", "Position", [460 308 490 322]);

    % 結線
    add_line(mdl, "StateX/1",      "EKF/1",    "autorouting", "on");
    add_line(mdl, "StateP/1",      "EKF/2",    "autorouting", "on");
    add_line(mdl, "Current/1",     "EKF/3",    "autorouting", "on");
    add_line(mdl, "VoltageMeas/1", "EKF/4",    "autorouting", "on");
    add_line(mdl, "Temperature/1", "EKF/5",    "autorouting", "on");
    add_line(mdl, "EKF/1",         "StateX/1", "autorouting", "on");
    add_line(mdl, "EKF/2",         "StateP/1", "autorouting", "on");
    add_line(mdl, "EKF/3",         "SocEst/1", "autorouting", "on");
    add_line(mdl, "EKF/4",         "SocStd/1", "autorouting", "on");

    addModelDescription(mdl, "セル電流 [A]、端子電圧の測定値 [V]、セル温度 [degC]", ...
        "拡張カルマンフィルタによるSOC推定", "SOC推定値 [-]、推定の標準偏差 [-]", [40 380]);

    if opts.Save
        root = currentProject().RootFolder;
        save_system(mdl, fullfile(root, "models", mdl + ".slx"));
    end
end
