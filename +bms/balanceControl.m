function bleed = balanceControl(vCells, bleedPrev, current, tempC, enableReq, bp)
%BALANCECONTROL パッシブセルバランスの放電指令を求める
%   bleed = bms.balanceControl(vCells, bleedPrev, current, tempC, enableReq, bp)
%   は、電圧が最も低いセルとの差に応じて、各セルの放電指令（0/1）を返す。
%   bleedPrev（前回の指令）を使ったヒステリシスで、頻繁なオンオフを防ぐ。

    allowed = enableReq > 0.5 ...
        && abs(current) <= bp.MaxCurrentA ...
        && min(vCells) >= bp.MinCellV ...
        && tempC <= bp.MaxTempC;

    dV = vCells - min(vCells);
    turnOn = dV >= bp.StartDeltaV;
    keepOn = (bleedPrev > 0.5) & (dV > bp.StopDeltaV);
    bleed = double(allowed) * double(turnOn | keepOn);
end
