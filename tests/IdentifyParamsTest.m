classdef (TestTags = {'Slow'}) IdentifyParamsTest < matlab.unittest.TestCase
    %IDENTIFYPARAMSTEST パラメータ同定 bms.identifyParams のテスト

    properties
        TrueParams
        Current
        TempC
        Truth
    end

    methods (TestClassSetup)
        function makeData(tc)
            % 既定値からずらしたパラメータを「実際の電池」とみなして試験データを作る
            p = bms.defaultCellParams();
            p.R0Ref = p.R0Ref * 1.3;
            p.R1    = p.R1    * 0.8;
            p.C1    = p.C1    * 1.2;
            p.R2    = p.R2    * 1.25;
            p.C2    = p.C2    * 0.7;
            tc.TrueParams = p;

            [~, tc.Current] = bms.hppcProfile();
            tc.TempC = 25 * ones(size(tc.Current));
            tc.Truth = bms.simulateCell(tc.Current, tc.TempC, Params=p);
        end
    end

    methods (Test)
        function recoversParamsFromCleanData(tc)
            % REQ-ID-001: ノイズのないデータから各パラメータを誤差5%以内で推定する
            [prm, info] = bms.identifyParams(tc.Current, tc.Truth.Voltage, tc.TempC);
            for f = ["R0Ref" "R1" "C1" "R2" "C2"]
                tc.verifyEqual(prm.(f), tc.TrueParams.(f), "RelTol", 0.05, f);
            end
            tc.verifyLessThan(info.Rmse, 5e-4);
        end

        function robustToSensorNoise(tc)
            % REQ-ID-002: 5 mVのノイズがあっても R0 を誤差5%以内で推定し、
            %             残差RMSEがノイズと同程度（6 mV未満）になる
            s = rng;
            tc.addTeardown(@() rng(s));
            rng(0, "twister");
            vMeas = tc.Truth.Voltage + 0.005 * randn(size(tc.Current));

            [prm, info] = bms.identifyParams(tc.Current, vMeas, tc.TempC);
            tc.verifyEqual(prm.R0Ref, tc.TrueParams.R0Ref, "RelTol", 0.05);
            tc.verifyLessThan(info.Rmse, 0.006);
        end

        function keepsKnownParams(tc)
            % 同定対象以外（OCVテーブル・容量・サンプル時間）は変更しない
            prm = bms.identifyParams(tc.Current, tc.Truth.Voltage, tc.TempC);
            p0 = bms.defaultCellParams();
            tc.verifyEqual(prm.OcvTable,   p0.OcvTable);
            tc.verifyEqual(prm.CapacityAh, p0.CapacityAh);
            tc.verifyEqual(prm.Ts,         p0.Ts);
        end

        function rejectsLengthMismatch(tc)
            tc.verifyError(@() bms.identifyParams(zeros(3, 1), zeros(2, 1), zeros(3, 1)), ...
                "bms:validators:lengthMismatch");
        end

        function rejectsInvalidInitialSoc(tc)
            tc.verifyError(@() bms.identifyParams(tc.Current, tc.Truth.Voltage, tc.TempC, ...
                InitialSoc=1.5), "bms:validators:socOutOfRange");
        end
        
        function warnsWhenNotConverged(tc)
            % 反復回数の上限に達して収束しなかった場合は、識別子付きの警告を出す
            tc.verifyWarning(@() bms.identifyParams(tc.Current, tc.Truth.Voltage, tc.TempC, ...
                MaxIterations=1), "bms:identifyParams:notConverged");
        end
    end
end
