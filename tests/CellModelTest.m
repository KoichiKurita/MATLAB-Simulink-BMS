classdef CellModelTest < matlab.unittest.TestCase
    %CELLMODELTEST セルモデル（m関数・Simulinkモデル）のテスト

    properties
        Prm
    end

    methods (TestClassSetup)
        function setupParams(tc)
            tc.Prm = bms.defaultCellParams();
        end
    end

    methods (Test)
        function coulombCounting(tc)
            % REQ-CELL-001: 1C放電を360秒続けるとSOCは0.1減少する
            n = round(360 / tc.Prm.Ts) + 1;
            out = bms.simulateCell(tc.Prm.CapacityAh * ones(n, 1), 25 * ones(n, 1));
            tc.verifyEqual(out.Soc(end), 0.8, "AbsTol", 1e-9);
        end

        function restKeepsOcv(tc)
            % REQ-CELL-002: 休止時（電流0）の端子電圧はOCVと一致する
            n = 100;
            out = bms.simulateCell(zeros(n, 1), 25 * ones(n, 1));
            tc.verifyEqual(out.Voltage, bms.ocv(0.9, tc.Prm) * ones(n, 1), "AbsTol", 1e-12);
            tc.verifyEqual(out.Soc, 0.9 * ones(n, 1), "AbsTol", 1e-12);
        end

        function lowTemperatureIncreasesDrop(tc)
            % REQ-CELL-003: 低温ほど放電時の電圧降下が大きい
            [~, vWarm] = bms.cellModelStep([0.5; 0; 0], 2.5, 25, tc.Prm);
            [~, vCold] = bms.cellModelStep([0.5; 0; 0], 2.5, 0, tc.Prm);
            tc.verifyLessThan(vCold, vWarm);
        end

        function invalidInitialSoc(tc)
            tc.verifyError(@() bms.simulateCell(0, 25, InitialState=[1.5; 0; 0]), ...
                "bms:simulateCell:socOutOfRange");
        end

        function lengthMismatch(tc)
            tc.verifyError(@() bms.simulateCell(zeros(3, 1), zeros(2, 1)), ?MException);
        end

        function simulinkMatchesReference(tc)
            % REQ-CELL-004: Simulinkモデルと参照実装（m関数）の出力が一致する
            mdl = "CellModel";
            if ~exist(mdl, "file")
                buildCellModel();
            end
            load_system(mdl);
            tc.addTeardown(@() close_system(mdl, 0));

            n = 1001;
            t = (0:n-1).' * tc.Prm.Ts;
            current = 2.5 * (mod(t, 20) < 10);   % 10秒放電・10秒休止の繰り返し
            tempC = 25 * ones(n, 1);

            in = Simulink.SimulationInput(mdl);
            in = in.setModelParameter("StopTime", num2str(t(end)));
            in = in.setExternalInput([t, current, tempC]);
            simOut = sim(in);

            ref = bms.simulateCell(current, tempC);
            tc.verifyEqual(simOut.yout{1}.Values.Data, ref.Voltage, "AbsTol", 1e-9);
            tc.verifyEqual(simOut.yout{2}.Values.Data, ref.Soc, "AbsTol", 1e-9);
        end
    end
end
