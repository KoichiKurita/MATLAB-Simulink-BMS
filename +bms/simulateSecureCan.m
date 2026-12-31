function out = simulateSecureCan(current, tempC, opts)
%SIMULATESECURECAN CANへの攻撃を模擬し、BMSが使う測定値を計算する
%   out = bms.simulateSecureCan(current, tempC) は、毎周期、正規のフレームの直後に
%   攻撃者がフレームを送る状況を模擬する。BMSは最後に受け入れた値を使う。
%
%   名前と値の引数:
%     Attack        "none"   攻撃なし
%                   "spoof"  鍵を知らずに、偽の測定値を作って送る
%                   "tamper" 正規のフレームの測定値だけを書き換えて送る
%                   "replay" 最初に記録した正規のフレームを再送する
%     AttackStart   攻撃を始める時刻 [s]（既定: 0）
%     Authenticate  受信側でMACとカウンターを検証するか（既定: true）
%
%   出力 out のフィールド:
%     Time, Current, TempC  時刻と、BMSが使う測定値
%     Accepted              攻撃者のフレームを受け入れたか

    arguments
        current (:,1) double {mustBeFinite, mustBeNonempty}
        tempC   (:,1) double {mustBeFinite, bms.mustBeSameLength(tempC, current)}
        opts.Attack (1,1) string {mustBeMember(opts.Attack, ["none" "spoof" "tamper" "replay"])} = "none"
        opts.AttackStart  (1,1) double {mustBeFinite} = 0
        opts.Authenticate (1,1) logical = true
    end

    sp = bms.defaultSecureCanParams();
    n = numel(current);
    out.Time     = (0:n-1).' * bms.defaultCellParams().Ts;
    out.Current  = zeros(n, 1);
    out.TempC    = zeros(n, 1);
    out.Accepted = false(n, 1);

    % 攻撃者が見せかけたい値（1 A、25 degC）。鍵を知らないので、正しいMACは付けられない
    fakePayload = bms.packMeasurement(1, 25, sp);
    recorded = bms.secureCanSend(current(1), tempC(1), 0, sp);

    txCounter = 0;
    rxCounter = 0;
    for k = 1:n
        [frame, txCounter] = bms.secureCanSend(current(k), tempC(k), txCounter, sp);
        [~, usedCurrent, usedTemp, rxCounter] = receive(frame, rxCounter, sp, opts.Authenticate);

        if opts.Attack ~= "none" && out.Time(k) >= opts.AttackStart
            switch opts.Attack
                case "spoof"
                    attackFrame = [fakePayload, uint8([mod(txCounter + 1, 256), 0, 0, 0])];
                case "tamper"
                    attackFrame = [fakePayload, frame(5:8)];
                otherwise
                    attackFrame = recorded;
            end
            [out.Accepted(k), c, t, rxCounter] = receive(attackFrame, rxCounter, sp, opts.Authenticate);
            if out.Accepted(k)
                usedCurrent = c;
                usedTemp = t;
            end
        end

        out.Current(k) = usedCurrent;
        out.TempC(k)   = usedTemp;
    end
end

function [accepted, current, tempC, counter] = receive(frame, counter, sp, authenticate)
    if authenticate
        [accepted, current, tempC, counter] = bms.secureCanReceive(frame, counter, sp);
    else
        accepted = true;   % 対策なしの受信側は、どのフレームもそのまま信じる
        [current, tempC] = bms.unpackMeasurement(frame(1:4), sp);
    end
end
