function out = simulateCell(current, tempC, opts)
%SIMULATECELL 電流・温度の時系列からセルモデルを計算する（参照実装）
%   out = bms.simulateCell(current, tempC) は既定パラメータで計算する。
%   Simulinkモデル CellModel と同じ計算を行い、バックツーバックテストに使う。
%
%   名前と値の引数:
%     Params        パラメータ構造体（既定: bms.defaultCellParams()）
%     InitialState  初期状態 [SOC; V1; V2]（既定: [0.9; 0; 0]）
%
%   出力 out のフィールド: Time, Soc, Voltage, State

    arguments
        current (:,1) double {mustBeFinite, mustBeNonempty}
        tempC   (:,1) double {mustBeFinite, mustBeSameLength(tempC, current)}
        opts.Params       (1,1) struct = bms.defaultCellParams()
        opts.InitialState (3,1) double {mustBeFinite} = [0.9; 0; 0]
    end

    prm = opts.Params;
    x = opts.InitialState;
    if x(1) < 0 || x(1) > 1
        error("bms:simulateCell:socOutOfRange", ...
            "初期SOCは0〜1の範囲で指定してください。");
    end

    n = numel(current);
    state = zeros(n, 3);
    vT = zeros(n, 1);
    for k = 1:n
        state(k, :) = x.';
        [x, vT(k)] = bms.cellModelStep(x, current(k), tempC(k), prm);
    end

    out.Time    = (0:n-1).' * prm.Ts;
    out.Soc     = state(:, 1);
    out.Voltage = vT;
    out.State   = state;
end

function mustBeSameLength(a, b)
    if numel(a) ~= numel(b)
        error("bms:simulateCell:lengthMismatch", ...
            "current と tempC は同じ長さにしてください。");
    end
end
