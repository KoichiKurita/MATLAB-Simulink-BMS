function out = simulateDiagnostics(s)
%SIMULATEDIAGNOSTICS 測定値の時系列に故障診断を適用する（参照実装）
%   Simulinkモデル SensorDiagnostics と同じ計算を行い、バックツーバックテストに使う。
%
%   出力 out のフィールド: Time, Current, TempC, DiagCode

    dp = bms.defaultDiagnosticParams();
    ts = bms.defaultCellParams().Ts;
    n = numel(s.Time);
    out.Time     = s.Time;
    out.Current  = zeros(n, 1);
    out.TempC    = zeros(n, 1);
    out.DiagCode = zeros(n, 1);

    x = dp.InitialState;
    for k = 1:n
        [x, out.Current(k), out.TempC(k), out.DiagCode(k)] = bms.diagnoseSensors( ...
            x, s.Voltage(k), s.Current(k), s.TempC(k), s.FrameOk(k), dp, ts);
    end
end
