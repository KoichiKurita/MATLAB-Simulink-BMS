function result = measureStepTime(numSteps)
%MEASURESTEPTIME 制御1周期分の計算時間を測定する
%   result = measureStepTime() は、CANフレームの検証、故障診断、保護判定、
%   SOC推定、セルバランスを順に1回ずつ計算する時間を繰り返し測り、
%   中央値・95パーセンタイル・最大値 [ms] を返す。
%
%   PC上のMATLABでの値で、車載マイコンでの処理時間を示すものではない。

    arguments
        numSteps (1,1) double {mustBeInteger, mustBePositive} = 500
    end

    prm = bms.defaultCellParams();
    ekf = bms.defaultEkfParams();
    pp  = bms.defaultProtectionParams();
    dp  = bms.defaultDiagnosticParams();
    bp  = bms.defaultBalanceParams();
    sp  = bms.defaultSecureCanParams();

    % 送信側の計算を含めないように、フレームと電圧を先に作っておく
    numWarmup = 50;    % 初回実行時の準備にかかる時間を除くため、結果に含めない
    n = numWarmup + numSteps;
    t = (0:n-1).' * prm.Ts;
    current = 1 + 3 * (mod(t, 10) >= 5);
    cellOut = bms.simulateCell(current, 25 * ones(n, 1));
    frames = zeros(n, 8, "uint8");
    txCounter = 0;
    for k = 1:n
        [frames(k, :), txCounter] = bms.secureCanSend(current(k), 25, txCounter, sp);
    end

    x = ekf.X0;
    P = ekf.P0;
    diagState = dp.InitialState;
    bleed = zeros(4, 1);
    rxCounter = 0;
    elapsedMs = zeros(n, 1);
    for k = 1:n
        v = cellOut.Voltage(k);
        startTime = tic;
        [accepted, i, tempC, rxCounter] = bms.secureCanReceive(frames(k, :), rxCounter, sp);
        [diagState, i, tempC, diagCode] = bms.diagnoseSensors( ...
            diagState, v, i, tempC, double(accepted), dp, prm.Ts);
        [isWarn, isFault, faultCode] = bms.evaluateProtection(v, i, tempC, pp);
        [~, isFault] = bms.addDiagnosticFault(isWarn, isFault, faultCode, diagCode);
        [x, P] = bms.ekfStep(x, P, i, v, tempC, prm, ekf);
        bleed = bms.balanceControl(v * ones(4, 1), bleed, i, tempC, double(~isFault), bp);
        elapsedMs(k) = 1000 * toc(startTime);
    end

    sorted = sort(elapsedMs(numWarmup+1:end));
    result.MedianMs = median(sorted);
    result.P95Ms    = sorted(ceil(0.95 * numSteps));
    result.MaxMs    = sorted(end);
    result.PeriodMs = 1000 * prm.Ts;
end
