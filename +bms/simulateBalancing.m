function out = simulateBalancing(current, tempC, enableReq, opts)
%SIMULATEBALANCING パックとバランス制御の閉ループを計算する（参照実装）
%   放電指令は1ステップ遅れてパックに反映する（Simulinkモデルと同じ）。
%
%   出力 out のフィールド: Time, Soc, Voltage, Bleed（各行が時刻、各列がセル）

    arguments
        current   (:,1) double {mustBeFinite, mustBeNonempty}
        tempC     (:,1) double {mustBeFinite, bms.mustBeSameLength(tempC, current)}
        enableReq (:,1) double {mustBeFinite, bms.mustBeSameLength(enableReq, current)}
        opts.InitialSoc (:,1) double {bms.mustBeValidSoc} = bms.defaultBalanceParams().InitialSoc
    end

    prm = bms.defaultCellParams();
    bp  = bms.defaultBalanceParams();
    n = numel(current);
    m = numel(opts.InitialSoc);

    x = [opts.InitialSoc.'; zeros(2, m)];
    bleed = zeros(m, 1);
    out.Time    = (0:n-1).' * prm.Ts;
    out.Soc     = zeros(n, m);
    out.Voltage = zeros(n, m);
    out.Bleed   = zeros(n, m);

    for k = 1:n
        out.Soc(k, :) = x(1, :);
        [x, v] = bms.packModelStep(x, current(k), tempC(k), bleed, prm, bp);
        bleed = bms.balanceControl(v, bleed, current(k), tempC(k), enableReq(k), bp);
        out.Voltage(k, :) = v.';
        out.Bleed(k, :)   = bleed.';
    end
end
