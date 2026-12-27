function [t, current, tempC] = drivingScenario(name)
%DRIVINGSCENARIO 検証用の運転シナリオ（1000秒）を生成する
%   name:
%     "rest"      休止（0 A）
%     "constant"  1C定電流放電
%     "pulse"     10秒放電・10秒休止の繰り返し
%     "urban"     市街地走行を模した加減速（回生充電を含む合成波形）
%     "cold"      pulse を -10 degC で実行
%     "hot"       pulse を 45 degC で実行

    arguments
        name (1,1) string {mustBeMember(name, ["rest" "constant" "pulse" "urban" "cold" "hot"])}
    end

    [t, pulse] = bms.pulseScenario(1000);
    urban = 1.5 + 2.0 * sin(2 * pi * t / 60) + 1.2 * sin(2 * pi * t / 17);

    currents = struct("rest", zeros(size(t)), "constant", 2.5 * ones(size(t)), ...
        "pulse", pulse, "urban", urban, "cold", pulse, "hot", pulse);
    temps = struct("rest", 25, "constant", 25, "pulse", 25, "urban", 25, "cold", -10, "hot", 45);

    current = currents.(name);
    tempC = temps.(name) * ones(size(t));
end
