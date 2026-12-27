function [isWarn, isFault, faultCode] = evaluateProtection(vCell, current, tempC, pp)
%EVALUATEPROTECTION 電圧・電流・温度をしきい値と比較し、警告・異常を判定する
%   [isWarn, isFault, faultCode] = bms.evaluateProtection(vCell, current, tempC, pp)
%
%   出力:
%     isWarn     警告レベル以上の状態か（異常も含む）
%     isFault    異常レベルの状態か
%     faultCode  異常の種類を表すビット和
%                  1: 過電圧  2: 低電圧  4: 過電流  8: 高温  16: 低温
%
%   Simulink の MATLAB Function ブロックから呼び出すため、コード生成に
%   対応した書き方にしている。

    ov = vCell > pp.OvFaultV;
    uv = vCell < pp.UvFaultV;
    oc = abs(current) > pp.OcFaultA;
    ot = tempC > pp.OtFaultC;
    ut = tempC < pp.UtFaultC;

    faultCode = 1 * double(ov) + 2 * double(uv) + 4 * double(oc) ...
              + 8 * double(ot) + 16 * double(ut);
    isFault = faultCode > 0;

    isWarn = isFault ...
        || vCell > pp.OvWarnV ...
        || vCell < pp.UvWarnV ...
        || abs(current) > pp.OcWarnA ...
        || tempC > pp.OtWarnC;
end
