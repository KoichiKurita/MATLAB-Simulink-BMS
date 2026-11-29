function v = ocv(soc, prm)
%OCV SOCから開回路電圧（OCV）を求める
%   v = bms.ocv(soc, prm) は prm.SocBp と prm.OcvTable の線形補間で
%   OCV [V] を返す。範囲外の SOC は 0〜1 に飽和させる。

    socSat = min(max(soc, 0), 1);
    v = interp1(prm.SocBp, prm.OcvTable, socSat, 'linear');
end
