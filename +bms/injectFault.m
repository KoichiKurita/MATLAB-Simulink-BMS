function s = injectFault(s, kind, startTime, endTime)
%INJECTFAULT 正常な測定値の時系列に、センサーや通信の故障を注入する
%   s = bms.injectFault(s, kind, startTime, endTime)
%
%   入力:
%     s     測定値の構造体（フィールド: Time, Voltage, Current, TempC, FrameOk）
%     kind  "loss"   CANフレームが届かない（電流と温度の受信値は0になる）
%           "open"   電圧センサーの断線（0 V になる）
%           "stuck"  電圧センサーの固着（開始時の値のまま動かない）
%           "noise"  電圧センサーのノイズ増加（標準偏差 20 mV）
%     startTime, endTime  故障の開始と終了 [s]（終了の時刻は含まない、既定: 最後まで）
%
%   "noise" は乱数を使うため、再現が必要なときは呼び出し側でシードを固定する。

    arguments
        s         (1,1) struct
        kind      (1,1) string {mustBeMember(kind, ["loss" "open" "stuck" "noise"])}
        startTime (1,1) double {mustBeNonnegative}
        endTime   (1,1) double = Inf
    end

    idx = s.Time >= startTime & s.Time < endTime;
    if ~any(idx)
        error("bms:injectFault:emptyRange", "故障を注入する時間が、データの範囲にありません。");
    end

    switch kind
        case "loss"
            s.FrameOk(idx) = 0;
            s.Current(idx) = 0;
            s.TempC(idx)   = 0;
        case "open"
            s.Voltage(idx) = 0;
        case "stuck"
            s.Voltage(idx) = s.Voltage(find(idx, 1));
        otherwise
            s.Voltage(idx) = s.Voltage(idx) + 0.020 * randn(nnz(idx), 1);
    end
end
