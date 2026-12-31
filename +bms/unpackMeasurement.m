function [current, tempC] = unpackMeasurement(payload, sp)
%UNPACKMEASUREMENT CANで受け取った4バイトの測定値を、電流と温度に戻す
%   [current, tempC] = bms.unpackMeasurement(payload, sp)
%   バイトの並びは bms.packMeasurement と同じ。

    current = fromBytes(payload(1:2)) * sp.CurrentLsbA;
    tempC   = fromBytes(payload(3:4)) * sp.TempLsbC;
end

function value = fromBytes(b)
    raw = double(b(1)) * 256 + double(b(2));
    value = mod(raw + 32768, 65536) - 32768;                   % 2の補数
end
