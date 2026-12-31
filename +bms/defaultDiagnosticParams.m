function dp = defaultDiagnosticParams()
%DEFAULTDIAGNOSTICPARAMS センサー・通信の故障診断の既定パラメータを返す
%
%   フィールド:
%     TimeoutS       正しいCANフレームが届かないとき、途絶と判定するまでの時間 [s]
%     MinValidV      電圧センサーの有効範囲の下限 [V]（下回れば断線・短絡）
%     MaxValidV      電圧センサーの有効範囲の上限 [V]（上回れば断線・短絡）
%     StuckDeltaV    電圧が動いたとみなす変化量 [V]
%     StuckDeltaA    電圧も動くはずだと判断する電流の変化量 [A]
%     StuckS         固着と判定するまでの時間 [s]
%     InitialState   診断の初期状態（6x1、bms.diagnoseSensors を参照）

    dp.TimeoutS     = 0.5;
    dp.MinValidV    = 1.0;
    dp.MaxValidV    = 4.8;
    dp.StuckDeltaV  = 0.002;
    dp.StuckDeltaA  = 1.0;
    dp.StuckS       = 0.5;
    dp.InitialState = [0; 0; 0; 0; 0; 25];
end
