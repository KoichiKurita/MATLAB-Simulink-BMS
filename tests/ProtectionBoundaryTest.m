classdef ProtectionBoundaryTest < matlab.unittest.TestCase
    %PROTECTIONBOUNDARYTEST 保護しきい値の境界値テスト

    properties (TestParameter)
        % At: しきい値ちょうど、Beyond: わずかに超えた値（電圧・電流・温度）
        Limit = struct( ...
            "overVoltage",  struct("At", [4.25 0  25], "Beyond", [4.2501 0  25]), ...
            "underVoltage", struct("At", [2.90 0  25], "Beyond", [2.8999 0  25]), ...
            "overCurrent",  struct("At", [3.7 7.5 25], "Beyond", [3.7 7.5001 25]), ...
            "overTemp",     struct("At", [3.7 0  60],  "Beyond", [3.7 0  60.001]), ...
            "underTemp",    struct("At", [3.7 0 -20],  "Beyond", [3.7 0 -20.001]));
    end

    methods (Test)
        function faultsOnlyBeyondLimit(tc, Limit)
            % REQ-SCN-005: しきい値ちょうどでは異常とせず、超えたら異常とする
            pp = bms.defaultProtectionParams();
            a = Limit.At;
            b = Limit.Beyond;
            [~, faultAt]     = bms.evaluateProtection(a(1), a(2), a(3), pp);
            [~, faultBeyond] = bms.evaluateProtection(b(1), b(2), b(3), pp);
            tc.verifyFalse(faultAt);
            tc.verifyTrue(faultBeyond);
        end
    end
end
