function payload = packMeasurement(current, tempC, sp)
%PACKMEASUREMENT 電流と温度を、CANで送る4バイトの測定値に変換する
%   payload = bms.packMeasurement(current, tempC, sp)
%
%   1-2 バイト目が電流、3-4 バイト目が温度。それぞれ符号つき16ビットで、
%   上位バイトを先に送る。範囲外の値は上限・下限に丸める。

    payload = [toBytes(current / sp.CurrentLsbA), toBytes(tempC / sp.TempLsbC)];
end

function b = toBytes(value)
    raw = mod(min(max(round(value), -32768), 32767), 65536);   % 2の補数
    b = uint8([floor(raw / 256), mod(raw, 256)]);
end
