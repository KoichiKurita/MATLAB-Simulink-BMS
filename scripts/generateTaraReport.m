function file = generateTaraReport(file)
%GENERATETARAREPORT 脅威分析の結果をMarkdownの表に出力する
%   generateTaraReport() は docs/security/tara-results.md を作成（上書き）する。

    arguments
        file (1,1) string = fullfile(currentProject().RootFolder, "docs", "security", "tara-results.md")
    end

    t = evaluateTara();
    rows = "| " + t.Id + " | " + string(t.Risk) + " | " + t.Asset + " | " + t.Threat ...
        + " | " + t.Damage + " | " + t.Impact + " | " + t.Feasibility + " | " + t.Treatment ...
        + " | " + t.Goal + " | " + t.Control + " | " + t.Status + " | " + t.Verification + " |";

    lines = [
        "# 脅威分析の結果"
        ""
        "`data/tara.csv` から `generateTaraReport` で生成しています。直接編集しないでください。"
        "評価の方法と前提は [tara.md](tara.md) を参照してください。"
        ""
        "| ID | リスク値 | 資産 | 脅威 | 被害 | 影響 | 攻撃の容易さ | 対応 | 目標 | 対策 | 状況 | 検証 |"
        "|---|---|---|---|---|---|---|---|---|---|---|---|"
        rows
        ];
    writelines(lines, file);
end
