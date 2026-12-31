function [frame, counter] = secureCanSend(current, tempC, counter, sp)
%SECURECANSEND 電流と温度を、認証つきの8バイトのCANフレームに変換する
%   [frame, counter] = bms.secureCanSend(current, tempC, counter, sp)
%
%   入力:
%     current  電流 [A]（放電が正）
%     tempC    温度 [degC]
%     counter  前回送信したカウンター（最初は0）
%     sp       bms.defaultSecureCanParams の構造体
%
%   フレームの構成:
%     1-4 バイト目  測定値（bms.packMeasurement）
%     5 バイト目    カウンターの下位8ビット
%     6-8 バイト目  MACの先頭24ビット

    arguments
        current (1,1) double {mustBeFinite}
        tempC   (1,1) double {mustBeFinite}
        counter (1,1) double {mustBeInteger, mustBeNonnegative}
        sp      (1,1) struct
    end

    if counter >= sp.MaxCounter
        error("bms:secureCan:counterExhausted", ...
            "カウンターが上限に達しました。鍵を更新してください。");
    end
    counter = counter + 1;

    payload = bms.packMeasurement(current, tempC, sp);
    frame = [payload, uint8(mod(counter, 256)), bms.secureCanMac(payload, counter, sp)];
end
