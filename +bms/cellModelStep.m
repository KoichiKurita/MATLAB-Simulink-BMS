function [xNext, vT] = cellModelStep(x, current, tempC, prm)
%CELLMODELSTEP 2RC等価回路セルモデルを1ステップ進める
%   [xNext, vT] = bms.cellModelStep(x, current, tempC, prm)
%
%   入力:
%     x        状態ベクトル [SOC; V1; V2]（3x1）
%     current  セル電流 [A]（放電を正）
%     tempC    セル温度 [degC]
%     prm      パラメータ構造体（bms.defaultCellParams）
%   出力:
%     xNext    次ステップの状態ベクトル（3x1）
%     vT       現ステップの端子電圧 [V]
%
%   Simulink の MATLAB Function ブロックから呼び出すため、コード生成に
%   対応した書き方にしている（入力検証は bms.simulateCell 側で行う）。

    soc = x(1);
    v1  = x(2);
    v2  = x(3);

    % 温度依存の直列抵抗（アレニウス型：低温ほど大きい）
    tK    = tempC + 273.15;
    tRefK = prm.TRefC + 273.15;
    r0    = prm.R0Ref * exp(prm.ArrheniusB * (1/tK - 1/tRefK));

    % 端子電圧
    vT = bms.ocv(soc, prm) - v1 - v2 - r0 * current;

    % 状態更新（RC対はゼロ次ホールドで厳密離散化）
    a1 = exp(-prm.Ts / (prm.R1 * prm.C1));
    a2 = exp(-prm.Ts / (prm.R2 * prm.C2));
    socNext = soc - current * prm.Ts / (3600 * prm.CapacityAh);
    v1Next  = a1 * v1 + prm.R1 * (1 - a1) * current;
    v2Next  = a2 * v2 + prm.R2 * (1 - a2) * current;

    xNext = [min(max(socNext, 0), 1); v1Next; v2Next];
end
