function bp = defaultBalanceParams()
%DEFAULTBALANCEPARAMS セルバランス制御の既定パラメータを返す
%
%   フィールド:
%     InitialSoc   各セルの初期SOC [-]（4セル、ばらつき3%）
%     BleedOhm     放電抵抗 [Ohm]
%     StartDeltaV  放電を始める最小セルとの電圧差 [V]
%     StopDeltaV   放電を止める最小セルとの電圧差 [V]
%     MaxCurrentA  バランス動作を許可する電流の上限 [A]
%     MinCellV     バランス動作を許可するセル電圧の下限 [V]
%     MaxTempC     バランス動作を許可する温度の上限 [degC]

    bp.InitialSoc  = [0.86; 0.85; 0.87; 0.84];
    bp.BleedOhm    = 20;
    bp.StartDeltaV = 0.010;
    bp.StopDeltaV  = 0.002;
    bp.MaxCurrentA = 0.5;
    bp.MinCellV    = 3.5;
    bp.MaxTempC    = 45;
end
