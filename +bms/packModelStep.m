function [xNext, vCells] = packModelStep(x, packCurrent, tempC, bleed, prm, bp)
%PACKMODELSTEP 直列セルのパックモデル（放電抵抗つき）を1ステップ進める
%   x は 3xN の状態行列（各列が [SOC; V1; V2]）、bleed は N個の放電指令（0/1）。
%   各セルの計算には bms.cellModelStep を使う。

    n = size(x, 2);
    xNext = zeros(3, n);
    vCells = zeros(n, 1);
    r0 = bms.seriesResistance(tempC, prm);

    for i = 1:n
        % 放電抵抗をつなぐ前の端子電圧から、放電電流を求める
        [~, vOpen] = bms.cellModelStep(x(:, i), packCurrent, tempC, prm);
        iBleed = double(bleed(i) > 0.5) * vOpen / (bp.BleedOhm + r0);
        [xNext(:, i), vCells(i)] = bms.cellModelStep(x(:, i), packCurrent + iBleed, tempC, prm);
    end
end
