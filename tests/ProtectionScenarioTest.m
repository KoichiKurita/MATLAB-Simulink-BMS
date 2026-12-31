classdef (TestTags = {'Simulink'}) ProtectionScenarioTest < matlab.unittest.TestCase
    %PROTECTIONSCENARIOTEST セルモデルの電圧波形で、過放電・過充電の保護を検証する

    properties (TestParameter)
        Case = struct( ...
            "overDischarge", struct("Soc0", 0.05, "I",  5, "Code", 2), ...
            "overCharge",    struct("Soc0", 0.97, "I", -5, "Code", 1));
    end

    methods (Test)
        function tripsOnCellVoltage(tc, Case)
            % REQ-SCN-004: 過放電・過充電で、しきい値を超えてから0.8秒以内に遮断する
            mdl = "ProtectionModel";
            load_system(mdl);
            tc.addTeardown(@() close_system(mdl, 0));

            n = 1501;   % 150秒
            t = (0:n-1).' * 0.1;
            current = Case.I * ones(n, 1);
            tempC = 25 * ones(n, 1);
            cellOut = bms.simulateCell(current, tempC, InitialState=[Case.Soc0; 0; 0]);

            in = Simulink.SimulationInput(mdl);
            in = in.setModelParameter("StopTime", num2str(t(end)));
            in = in.setExternalInput([t, cellOut.Voltage, current, tempC, zeros(n, 2)]);
            simOut = sim(in);
            contactor = simOut.yout{1}.Values.Data;
            faultCode = simOut.yout{3}.Values.Data;

            pp = bms.defaultProtectionParams();
            tCross = t(find(cellOut.Voltage > pp.OvFaultV | cellOut.Voltage < pp.UvFaultV, 1));
            tTrip  = t(find(contactor == 0, 1));
            tc.assertNotEmpty(tTrip, "コンタクタが開いていない");
            tc.verifyGreaterThanOrEqual(tTrip - tCross, 0.5 - 1e-9);
            tc.verifyLessThanOrEqual(tTrip - tCross, 0.8 + 1e-9);
            tc.verifyEqual(contactor(end), 0);
            tc.verifyEqual(faultCode(end), Case.Code);
        end
    end
end
