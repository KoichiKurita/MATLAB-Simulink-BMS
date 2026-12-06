function r0 = seriesResistance(tempC, prm)
%SERIESRESISTANCE 温度依存の直列抵抗 R0 を求める（アレニウス型）
%   r0 = bms.seriesResistance(tempC, prm) は、セル温度 tempC [degC] での
%   直列抵抗 [Ohm] を返す。低温ほど大きくなる。

    tK    = tempC + 273.15;
    tRefK = prm.TRefC + 273.15;
    r0    = prm.R0Ref * exp(prm.ArrheniusB * (1/tK - 1/tRefK));
end
