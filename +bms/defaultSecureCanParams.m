function sp = defaultSecureCanParams()
%DEFAULTSECURECANPARAMS CANメッセージ認証の既定パラメータを返す
%
%   フィールド:
%     Key          鍵（16バイト）。公開されているテスト用の値（RFC 4493）
%     DataId       メッセージの種類を表す番号
%     CurrentLsbA  電流の分解能 [A]
%     TempLsbC     温度の分解能 [degC]
%     MaxCounter   カウンターの最大値（32ビット）
%
%   実製品の鍵はソースコードに書かず、HSMなどの安全な領域で管理する。

    sp.Key         = uint8([43 126 21 22 40 174 210 166 171 247 21 136 9 207 79 60]);
    sp.DataId      = 256;
    sp.CurrentLsbA = 0.01;
    sp.TempLsbC    = 0.1;
    sp.MaxCounter  = 2^32 - 1;
end
