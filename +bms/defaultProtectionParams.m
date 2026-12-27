function pp = defaultProtectionParams()
%DEFAULTPROTECTIONPARAMS 保護制御の既定しきい値と時間パラメータを返す
%
%   フィールド:
%     OvWarnV, OvFaultV   過電圧の警告／異常しきい値 [V]
%     UvWarnV, UvFaultV   低電圧の警告／異常しきい値 [V]
%     OcWarnA, OcFaultA   過電流（充放電とも絶対値）の警告／異常しきい値 [A]
%     OtWarnC, OtFaultC   高温の警告／異常しきい値 [degC]
%     UtFaultC            低温の異常しきい値 [degC]
%     WarnDebounceS       警告と判定するまでの継続時間 [s]
%     FaultDebounceS      異常と確定するまでの継続時間 [s]
%     WarnClearS          警告を解除するまでの正常継続時間 [s]

    pp.OvWarnV        = 4.15;
    pp.OvFaultV       = 4.25;
    pp.UvWarnV        = 3.10;
    pp.UvFaultV       = 2.90;
    pp.OcWarnA        = 5.0;
    pp.OcFaultA       = 7.5;
    pp.OtWarnC        = 50;
    pp.OtFaultC       = 60;
    pp.UtFaultC       = -20;
    pp.WarnDebounceS  = 0.2;
    pp.FaultDebounceS = 0.5;
    pp.WarnClearS     = 1.0;
end
