function prm = defaultCellParams()
%DEFAULTCELLPARAMS 2RC等価回路セルモデルの既定パラメータを返す
%   prm = bms.defaultCellParams() は、公称容量 2.5 Ah のリチウムイオンセルを
%   想定したパラメータ構造体を返す。
%
%   フィールド:
%     Ts          サンプル時間 [s]
%     CapacityAh  公称容量 [Ah]
%     R0Ref       基準温度での直列抵抗 [Ohm]
%     R1, C1      第1RC対 [Ohm], [F]（時定数 約20 s）
%     R2, C2      第2RC対 [Ohm], [F]（時定数 約160 s）
%     TRefC       基準温度 [degC]
%     ArrheniusB  R0 の温度依存係数 [K]
%     SocBp       OCVテーブルのSOCブレークポイント [-]
%     OcvTable    OCVテーブル [V]

    prm.Ts         = 0.1;
    prm.CapacityAh = 2.5;
    prm.R0Ref      = 0.015;
    prm.R1         = 0.010;
    prm.C1         = 2000;
    prm.R2         = 0.008;
    prm.C2         = 20000;
    prm.TRefC      = 25;
    prm.ArrheniusB = 3000;
    prm.SocBp      = 0:0.1:1;
    prm.OcvTable   = [3.00 3.45 3.55 3.62 3.66 3.70 3.75 3.82 3.92 4.05 4.20];
end
