function [t, current, tempC] = pulseScenario(durationS, opts)
%PULSESCENARIO 検証用のパルス放電シナリオ（放電と休止の繰り返し）を生成する
%   [t, current, tempC] = bms.pulseScenario(durationS) は、既定で
%   「2.5 Aで10秒放電・10秒休止」を durationS 秒くり返す時系列を返す。
%
%   名前と値の引数:
%     Ts        サンプル時間 [s]（既定: 0.1）
%     CurrentA  放電電流 [A]（既定: 2.5）
%     PeriodS   放電＋休止の周期 [s]（既定: 20、前半が放電）
%     TempC     セル温度 [degC]（既定: 25、一定）

    arguments
        durationS     (1,1) double {mustBePositive}
        opts.Ts       (1,1) double {mustBePositive} = 0.1
        opts.CurrentA (1,1) double {mustBePositive} = 2.5
        opts.PeriodS  (1,1) double {mustBePositive} = 20
        opts.TempC    (1,1) double {mustBeFinite} = 25
    end

    n = round(durationS / opts.Ts) + 1;
    t = (0:n-1).' * opts.Ts;
    current = opts.CurrentA * (mod(t, opts.PeriodS) < opts.PeriodS / 2);
    tempC = opts.TempC * ones(n, 1);
end
