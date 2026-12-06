function mustBeSameLength(a, b)
%MUSTBESAMELENGTH 2つの入力の要素数が等しいことを検証する（arguments ブロック用）
%   bms.mustBeSameLength(a, b) は、numel(a) と numel(b) が異なる場合に
%   エラー bms:validators:lengthMismatch を発生させる。

    if numel(a) ~= numel(b)
        error("bms:validators:lengthMismatch", ...
            "入力の時系列は同じ長さにしてください（%d と %d）。", numel(a), numel(b));
    end
end
