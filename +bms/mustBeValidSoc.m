function mustBeValidSoc(soc)
%MUSTBEVALIDSOC SOCが0以上1以下であることを検証する（arguments ブロック用）
%   bms.mustBeValidSoc(soc) は、soc に 0 未満または 1 を超える値が含まれる場合に
%   エラー bms:validators:socOutOfRange を発生させる。

    if any(soc < 0 | soc > 1, "all")
        error("bms:validators:socOutOfRange", "SOCは0〜1の範囲で指定してください。");
    end
end
