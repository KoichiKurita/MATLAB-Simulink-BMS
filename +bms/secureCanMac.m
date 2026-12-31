function mac = secureCanMac(payload, counter, sp)
%SECURECANMAC 測定値とカウンターから、送信用の短いMAC（3バイト）を計算する
%   mac = bms.secureCanMac(payload, counter, sp)
%
%   データID（2バイト）、測定値（4バイト）、カウンターの全体（4バイト）を
%   つないだ10バイトのAES-CMACを計算し、先頭の3バイトを返す。

    idBytes      = mod(floor(sp.DataId ./ [256 1]), 256);
    counterBytes = mod(floor(counter ./ 256.^(3:-1:0)), 256);
    full = bms.aesCmac([uint8(idBytes), payload, uint8(counterBytes)], sp.Key);
    mac = full(1:3);
end
