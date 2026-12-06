function [prm, info] = identifyParams(current, voltage, tempC, opts)
%IDENTIFYPARAMS 電流・電圧の測定データから等価回路パラメータを同定する
%   [prm, info] = bms.identifyParams(current, voltage, tempC) は、シミュレーション
%   電圧と測定電圧の二乗誤差が最小になるよう、lsqnonlin で R0Ref, R1, C1, R2, C2
%   を推定する。OCVテーブル・容量・サンプル時間は既知として InitialParams の値を使う。
%
%   名前と値の引数:
%     InitialParams  既知パラメータと初期推定値（既定: bms.defaultCellParams()）
%     InitialSoc     試験開始時のSOC（既定: 0.9）
%     SearchRange    初期値に対する探索範囲の倍率（既定: 10 → 1/10〜10倍）
%     MaxIterations  最大反復回数（既定: 400）
%     Display        lsqnonlin の表示（"off" | "iter" | "final"）
%
%   出力:
%     prm   同定後のパラメータ構造体
%     info  Rmse [V], Residual [V], ExitFlag, Iterations, FuncCount
%
%   See also lsqnonlin, bms.simulateCell, bms.hppcProfile

    arguments
        current (:,1) double {mustBeFinite, mustBeNonempty}
        voltage (:,1) double {mustBeFinite, bms.mustBeSameLength(voltage, current)}
        tempC   (:,1) double {mustBeFinite, bms.mustBeSameLength(tempC, current)}
        opts.InitialParams (1,1) struct = bms.defaultCellParams()
        opts.InitialSoc    (1,1) double {bms.mustBeValidSoc} = 0.9
        opts.SearchRange   (1,1) double {mustBeGreaterThan(opts.SearchRange, 1)} = 10
        opts.MaxIterations (1,1) double {mustBeInteger, mustBePositive} = 400
        opts.Display       (1,1) string {mustBeMember(opts.Display, ["off" "iter" "final"])} = "off"
    end

    p0 = opts.InitialParams;
    x0 = [opts.InitialSoc; 0; 0];

    % 正の値を保ち、桁の違うパラメータを同じスケールで扱うため対数空間で探索する
    theta0 = log([p0.R0Ref; p0.R1; p0.C1; p0.R2; p0.C2]);
    lb = theta0 - log(opts.SearchRange);
    ub = theta0 + log(opts.SearchRange);

    residualFcn = @(theta) simulateVoltage(theta, p0, current, tempC, x0) - voltage;
    options = optimoptions("lsqnonlin", "Display", opts.Display, ...
        "FunctionTolerance", 1e-12, "StepTolerance", 1e-10, ...
        "MaxIterations", opts.MaxIterations);

    [thetaHat, ~, residual, exitFlag, output] = lsqnonlin(residualFcn, theta0, lb, ub, options);

    if exitFlag <= 0
        warning("bms:identifyParams:notConverged", ...
            "パラメータ同定が収束しませんでした（exitflag = %d）。", exitFlag);
    end

    prm = applyTheta(p0, thetaHat);
    info.Rmse       = sqrt(mean(residual.^2));
    info.Residual   = residual;
    info.ExitFlag   = exitFlag;
    info.Iterations = output.iterations;
    info.FuncCount  = output.funcCount;
end

function v = simulateVoltage(theta, p0, current, tempC, x0)
    out = bms.simulateCell(current, tempC, Params=applyTheta(p0, theta), InitialState=x0);
    v = out.Voltage;
end

function prm = applyTheta(prm, theta)
    v = exp(theta);
    prm.R0Ref = v(1);
    prm.R1    = v(2);
    prm.C1    = v(3);
    prm.R2    = v(4);
    prm.C2    = v(5);
end
