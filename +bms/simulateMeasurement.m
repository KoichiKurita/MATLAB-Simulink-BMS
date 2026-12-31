function s = simulateMeasurement(current, tempC)
%SIMULATEMEASUREMENT 故障のないときに、BMSが受け取る測定値の時系列を作る
%   s = bms.simulateMeasurement(current, tempC) は、セルモデルで電圧を計算し、
%   bms.injectFault と bms.simulateDiagnostics で使う構造体を返す。

    out = bms.simulateCell(current, tempC);
    s.Time    = out.Time;
    s.Voltage = out.Voltage;
    s.Current = current(:);
    s.TempC   = tempC(:);
    s.FrameOk = ones(numel(current), 1);
end
