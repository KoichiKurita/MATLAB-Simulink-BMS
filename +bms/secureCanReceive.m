function [accepted, current, tempC, counter] = secureCanReceive(frame, counter, sp)
%SECURECANRECEIVE CANフレームを検証し、正しいときだけ電流と温度を取り出す
%   [accepted, current, tempC, counter] = bms.secureCanReceive(frame, counter, sp)
%
%   入力:
%     frame    受信した8バイトのフレーム [uint8]
%     counter  最後に受け入れたカウンター（最初は0）
%     sp       bms.defaultSecureCanParams の構造体
%
%   検証に失敗したときは accepted が false、current と tempC が NaN になり、
%   counter は変わらない。
%
%   受信した下位8ビットから、前回より大きい最小のカウンターを復元してMACを確かめる。
%   そのため、改ざんと再送はどちらもMACの不一致として検出される。

    arguments
        frame   (1,8) uint8
        counter (1,1) double {mustBeInteger, mustBeNonnegative}
        sp      (1,1) struct
    end

    current = NaN;
    tempC = NaN;

    step = mod(double(frame(5)) - counter, 256);
    if step == 0
        step = 256;
    end
    candidate = counter + step;

    accepted = candidate <= sp.MaxCounter;
    if accepted
        expected = bms.secureCanMac(frame(1:4), candidate, sp);
        accepted = sum(bitxor(expected, frame(6:8))) == 0;   % 途中で打ち切らず全バイトを比較
    end

    if accepted
        counter = candidate;
        [current, tempC] = bms.unpackMeasurement(frame(1:4), sp);
    end
end
