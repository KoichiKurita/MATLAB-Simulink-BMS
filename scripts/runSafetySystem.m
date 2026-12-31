function out = runSafetySystem(s, opts)
%RUNSAFETYSYSTEM 測定値の時系列を、統合モデル SafetySystem に入力して実行する
%   out = runSafetySystem(s) の s は bms.simulateMeasurement の構造体。
%
%   名前と値の引数:
%     Reset  リセット要求の時系列（既定: なし）
%
%   出力 out のフィールド: Time, Contactor, State, FaultCode

    arguments
        s          (1,1) struct
        opts.Reset (:,1) double = zeros(numel(s.Time), 1)
    end

    in = Simulink.SimulationInput("SafetySystem");
    in = in.setModelParameter("StopTime", num2str(s.Time(end)));
    in = in.setExternalInput([s.Time, s.Voltage, s.Current, s.TempC, s.FrameOk, opts.Reset]);
    simOut = sim(in);
    out.Time      = s.Time;
    out.Contactor = simOut.yout{1}.Values.Data;
    out.State     = simOut.yout{2}.Values.Data;
    out.FaultCode = simOut.yout{3}.Values.Data;
end
