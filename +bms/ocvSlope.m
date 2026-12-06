function d = ocvSlope(soc, prm)
%OCVSLOPE OCV-SOC特性の傾き dOCV/dSOC を求める
%   d = bms.ocvSlope(soc, prm) は、線形補間テーブルの該当区間の傾き [V/-]
%   を返す。EKF の観測ヤコビアンに使う。コード生成に対応した書き方にしている。

    socSat = min(max(soc, 0), 1);
    bp = prm.SocBp;
    tb = prm.OcvTable;

    idx = 1;
    for k = 1:numel(bp) - 1
        if socSat >= bp(k)
            idx = k;
        end
    end
    d = (tb(idx + 1) - tb(idx)) / (bp(idx + 1) - bp(idx));
end
