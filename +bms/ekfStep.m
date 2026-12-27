function [xNext, PNext, socEst, vPred] = ekfStep(x, P, current, vMeas, tempC, prm, ekf)
%EKFSTEP 拡張カルマンフィルタによるSOC推定を1ステップ進める
%   [xNext, PNext, socEst, vPred] = bms.ekfStep(x, P, current, vMeas, tempC, prm, ekf)
%
%   入力:
%     x, P     現ステップの事前推定 [SOC; V1; V2] と誤差共分散
%     current  セル電流 [A]（放電を正）
%     vMeas    端子電圧の測定値 [V]
%     tempC    セル温度 [degC]
%     prm      セルパラメータ（bms.defaultCellParams）
%     ekf      EKFパラメータ（bms.defaultEkfParams）
%   出力:
%     xNext, PNext  次ステップの事前推定と誤差共分散
%     socEst        現ステップのSOC推定値（観測更新後）
%     vPred         観測更新前の端子電圧予測 [V]
%
%   Simulink の MATLAB Function ブロックから呼び出すため、コード生成に
%   対応した書き方にしている（入力検証は bms.SocEstimator 側で行う）。

    r0 = bms.seriesResistance(tempC, prm);

    % --- 観測更新（反復EKF：更新後の推定値で線形化をやり直す） ---
    vPred = bms.ocv(x(1), prm) - x(2) - x(3) - r0 * current;
    xPrior = x;
    H = zeros(1, 3);
    K = zeros(3, 1);
    for i = 1:ekf.NumIter
        h = bms.ocv(x(1), prm) - x(2) - x(3) - r0 * current;
        H = [bms.ocvSlope(x(1), prm), -1, -1];
        S = H * P * H.' + ekf.R;
        K = P * H.' / S;
        x = xPrior + K * (vMeas - h - H * (xPrior - x));
        x(1) = min(max(x(1), 0), 1);
    end

    % Joseph形式で共分散を更新（数値誤差で対称正定値が崩れるのを防ぐ）
    IKH = eye(3) - K * H;
    P = IKH * P * IKH.' + K * ekf.R * K.';
    socEst = x(1);

    % --- 時間更新（予測） ---
    a1 = exp(-prm.Ts / (prm.R1 * prm.C1));
    a2 = exp(-prm.Ts / (prm.R2 * prm.C2));
    A = diag([1, a1, a2]);
    B = [-prm.Ts / (3600 * prm.CapacityAh); prm.R1 * (1 - a1); prm.R2 * (1 - a2)];

    xNext = A * x + B * current;
    xNext(1) = min(max(xNext(1), 0), 1);
    PNext = A * P * A.' + ekf.Q;
    PNext = (PNext + PNext.') / 2;
end
