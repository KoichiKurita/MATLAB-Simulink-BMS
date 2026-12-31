function t = evaluateTara(file)
%EVALUATETARA 脅威の一覧（CSV）を読み込み、リスク値を計算する
%   t = evaluateTara() は data/tara.csv を読み込み、影響（Impact）と攻撃の容易さ
%   （Feasibility）からリスク値（1〜5）を求め、リスクの高い順に並べて返す。

    arguments
        file (1,1) string {mustBeFile} = fullfile(currentProject().RootFolder, "data", "tara.csv")
    end

    t = readtable(file, TextType="string", Delimiter=",", Encoding="UTF-8");

    impacts       = ["Negligible" "Moderate" "Major" "Severe"];
    feasibilities = ["Very low" "Low" "Medium" "High"];
    riskMatrix = [        % 行: 影響、列: 攻撃の容易さ
        1 1 1 1
        1 2 2 3
        1 2 3 4
        2 3 4 5];

    [impactOk, i] = ismember(t.Impact, impacts);
    [feasibilityOk, f] = ismember(t.Feasibility, feasibilities);
    if ~all(impactOk & feasibilityOk)
        error("bms:tara:invalidRating", "評価の値が正しくありません: %s", ...
            strjoin(t.Id(~(impactOk & feasibilityOk)), ", "));
    end

    t.Risk = riskMatrix(sub2ind(size(riskMatrix), i, f));
    t = sortrows(t, ["Risk" "Id"], ["descend" "ascend"]);
end
