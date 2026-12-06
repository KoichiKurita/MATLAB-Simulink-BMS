function [t, current] = hppcProfile(opts)
%HPPCPROFILE パラメータ同定用のHPPC風パルス電流パターンを生成する
%   [t, current] = bms.hppcProfile() は、休止→放電→長い休止→半分の電流で放電→
%   長い休止の電流パターン（約990秒）を返す。短い時定数（放電直後の変化）と
%   長い時定数（休止中の電圧回復）の両方を含むため、2つのRC対を同定しやすい。
%
%   名前と値の引数:
%     Ts          サンプル時間 [s]（既定: 0.1）
%     DischargeA  放電電流 [A]（既定: 2.5、1C相当）

    arguments
        opts.Ts         (1,1) double {mustBePositive} = 0.1
        opts.DischargeA (1,1) double {mustBePositive} = 2.5
    end

    % [継続時間 s, 電流の倍率]
    segments = [
         10  0
         60  1
        400  0
        120  0.5
        400  0
        ];
    counts  = round(segments(:, 1) / opts.Ts);
    current = repelem(segments(:, 2) * opts.DischargeA, counts);
    t = (0:numel(current) - 1).' * opts.Ts;
end
