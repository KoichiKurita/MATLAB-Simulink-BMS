function [xNext, currentUsed, tempUsed, diagCode] = diagnoseSensors(x, vCell, current, tempC, frameOk, dp, ts)
%DIAGNOSESENSORS 通信途絶・断線・固着を診断し、保護に使う測定値を決める
%   [xNext, currentUsed, tempUsed, diagCode] = ...
%       bms.diagnoseSensors(x, vCell, current, tempC, frameOk, dp, ts)
%
%   入力:
%     x        診断の状態（6x1）
%                [途絶の継続回数; 電圧の基準値; 電流の基準値; 固着の疑いの回数; 前回の電流; 前回の温度]
%     vCell    セル電圧の測定値 [V]（BMSに直接配線）
%     current  CANで受信した電流 [A]
%     tempC    CANで受信した温度 [degC]
%     frameOk  認証に成功したフレームを受信したか（1: 受信、0: なし）
%     dp, ts   診断のパラメータと、サンプル時間 [s]
%
%   出力:
%     xNext                  次の状態
%     currentUsed, tempUsed  保護に使う値（受信できないときは前回の値を保持）
%     diagCode               診断結果のビット和（32: 通信途絶  64: 断線  128: 固着）
%
%   Simulink の MATLAB Function ブロックから呼び出すため、コード生成に
%   対応した書き方にしている。

    % 通信途絶: 正しいフレームが届かない状態が続いている
    if frameOk > 0.5
        missed = 0;
        currentUsed = current;
        tempUsed = tempC;
    else
        missed = x(1) + 1;
        currentUsed = x(5);
        tempUsed = x(6);
    end
    isLost = missed >= round(dp.TimeoutS / ts);

    % 断線: 電池ではありえない電圧になっている
    isOpen = vCell < dp.MinValidV || vCell > dp.MaxValidV;

    % 固着: 電流が大きく変わったのに、電圧が動かない
    % 受信が抜けた直後は、変化前の電流と比べて誤判定しないように、基準値を取り直す
    wasLost = x(1) > 0;
    vRef = x(2);
    iRef = x(3);
    suspect = x(4);
    if isOpen || wasLost || abs(vCell - vRef) > dp.StuckDeltaV
        vRef = vCell;
        iRef = currentUsed;
        suspect = 0;
    elseif abs(currentUsed - iRef) >= dp.StuckDeltaA
        suspect = suspect + 1;
    end
    isStuck = suspect >= round(dp.StuckS / ts);

    diagCode = 32 * double(isLost) + 64 * double(isOpen) + 128 * double(isStuck);
    xNext = [missed; vRef; iRef; suspect; currentUsed; tempUsed];
end
