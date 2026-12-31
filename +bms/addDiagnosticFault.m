function [isWarn, isFault, faultCode] = addDiagnosticFault(isWarn, isFault, faultCode, diagCode)
%ADDDIAGNOSTICFAULT しきい値判定の結果に、故障診断の結果を加える
%   診断で故障が見つかったとき（diagCode > 0）は、測定値が正常に見えても異常とする。

    hasDiagFault = diagCode > 0;
    isWarn    = isWarn || hasDiagFault;
    isFault   = isFault || hasDiagFault;
    faultCode = faultCode + diagCode;
end
