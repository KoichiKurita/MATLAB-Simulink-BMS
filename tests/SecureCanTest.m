classdef SecureCanTest < matlab.unittest.TestCase
    %SECURECANTEST CANメッセージの認証（MACとカウンター）を検証する

    properties
        Sp
    end

    properties (TestParameter)
        ByteIndex = num2cell(1:8);
        Measurement = struct( ...
            "discharge", [2.5, 25], ...
            "charge",    [-6.25, -10.5], ...
            "zero",      [0, 0]);
        Attack = {"spoof", "tamper", "replay"};
    end

    methods (TestClassSetup)
        function setupParams(tc)
            tc.Sp = bms.defaultSecureCanParams();
        end
    end

    methods (Test)
        function acceptsGenuineFrame(tc, Measurement)
            % REQ-SEC-003: 正規のフレームは受け入れ、測定値を正しく取り出す
            [frame, tx] = bms.secureCanSend(Measurement(1), Measurement(2), 0, tc.Sp);
            tc.verifySize(frame, [1 8]);
            [accepted, current, tempC, rx] = bms.secureCanReceive(frame, 0, tc.Sp);
            tc.verifyTrue(accepted);
            tc.verifyEqual([current, tempC], Measurement, "AbsTol", 1e-9);
            tc.verifyEqual(rx, tx);
        end

        function rejectsTamperedFrame(tc, ByteIndex)
            % REQ-SEC-003: どのバイトを1ビット変えても拒否する
            frame = bms.secureCanSend(2.5, 25, 0, tc.Sp);
            frame(ByteIndex) = bitxor(frame(ByteIndex), uint8(1));
            [accepted, current, tempC, rx] = bms.secureCanReceive(frame, 0, tc.Sp);
            tc.verifyFalse(accepted);
            tc.verifyEqual([current, tempC], [NaN NaN]);
            tc.verifyEqual(rx, 0);
        end

        function rejectsWrongKey(tc)
            % REQ-SEC-003: 別の鍵で作ったフレームを拒否する
            other = tc.Sp;
            other.Key(1) = bitxor(other.Key(1), uint8(1));
            frame = bms.secureCanSend(2.5, 25, 0, other);
            tc.verifyFalse(bms.secureCanReceive(frame, 0, tc.Sp));
        end

        function rejectsReplayedFrame(tc)
            % REQ-SEC-004: 受信済みのフレームは、直後でも、256回より後でも拒否する
            [first, tx] = bms.secureCanSend(2.5, 25, 0, tc.Sp);
            [~, ~, ~, rx] = bms.secureCanReceive(first, 0, tc.Sp);
            tc.verifyFalse(bms.secureCanReceive(first, rx, tc.Sp));

            for k = 1:300
                [frame, tx] = bms.secureCanSend(2.5, 25, tx, tc.Sp);
                [accepted, ~, ~, rx] = bms.secureCanReceive(frame, rx, tc.Sp);
                tc.assertTrue(accepted);
            end
            tc.verifyEqual(rx, 301);
            tc.verifyFalse(bms.secureCanReceive(first, rx, tc.Sp));
        end

        function toleratesLostFrames(tc)
            % REQ-SEC-005: 連続255回までの受信抜けなら、次のフレームから復帰できる
            frame = bms.secureCanSend(2.5, 25, 255, tc.Sp);
            tc.verifyTrue(bms.secureCanReceive(frame, 0, tc.Sp));
            frame = bms.secureCanSend(2.5, 25, 256, tc.Sp);
            tc.verifyFalse(bms.secureCanReceive(frame, 0, tc.Sp));
        end

        function stopsWhenCounterIsExhausted(tc)
            % REQ-SEC-004: カウンターは一周させない（過去の値を再利用しない）
            last = tc.Sp.MaxCounter;
            [frame, tx] = bms.secureCanSend(2.5, 25, last - 1, tc.Sp);
            tc.verifyEqual(tx, last);
            [accepted, ~, ~, rx] = bms.secureCanReceive(frame, last - 1, tc.Sp);
            tc.verifyTrue(accepted);
            tc.verifyFalse(bms.secureCanReceive(frame, rx, tc.Sp));
            tc.verifyError(@() bms.secureCanSend(2.5, 25, last, tc.Sp), ...
                "bms:secureCan:counterExhausted");
        end

        function saturatesOutOfRangeValues(tc)
            % 範囲外の値で符号が反転しないこと（大きな放電電流が充電に見えない）
            payload = bms.packMeasurement(1000, -1e5, tc.Sp);
            [current, tempC] = bms.unpackMeasurement(payload, tc.Sp);
            tc.verifyEqual(current, 327.67, "AbsTol", 1e-9);
            tc.verifyEqual(tempC, -3276.8, "AbsTol", 1e-9);
        end

        function attackHidesOvercurrentWithoutAuthentication(tc, Attack)
            % 対策がないと、攻撃によって過電流が隠される（対策の必要性の確認）
            [current, tempC] = attackScenario();
            out = bms.simulateSecureCan(current, tempC, ...
                Attack=Attack, AttackStart=1, Authenticate=false);
            tc.verifyEqual(nnz(out.Accepted), nnz(out.Time >= 1));
            tc.verifyLessThan(max(out.Current), bms.defaultProtectionParams().OcFaultA);
        end

        function authenticationKeepsTrueMeasurement(tc, Attack)
            % REQ-SEC-003, REQ-SEC-004: 攻撃中も正しい測定値を使い続ける
            [current, tempC] = attackScenario();
            out = bms.simulateSecureCan(current, tempC, Attack=Attack, AttackStart=1);
            tc.verifyFalse(any(out.Accepted));
            tc.verifyEqual(out.Current, current, "AbsTol", 1e-9);
            tc.verifyEqual(out.TempC, tempC, "AbsTol", 1e-9);
        end

        function noAttackPassesThrough(tc)
            [current, tempC] = attackScenario();
            out = bms.simulateSecureCan(current, tempC);
            tc.verifyFalse(any(out.Accepted));
            tc.verifyEqual(out.Current, current, "AbsTol", 1e-9);
        end
    end
end

function [current, tempC] = attackScenario()
    % 1 A で放電中、2秒後に過電流（8 A）になる
    current = [ones(20, 1); 8 * ones(20, 1)];
    tempC = 25 * ones(40, 1);
end
