function chart = addMatlabFunctionBlock(blockPath, scriptLines, dataSizes, position)
%ADDMATLABFUNCTIONBLOCK MATLAB Functionブロックを追加し、コードとデータサイズを設定する
%   chart = addMatlabFunctionBlock(blockPath, scriptLines, dataSizes, position)
%
%   入力:
%     blockPath    追加先のブロックパス（例: "CellModel/CellDynamics"）
%     scriptLines  関数コード（string配列、1要素1行）
%     dataSizes    データ名をフィールド、サイズ文字列を値とする構造体
%                  （例: struct("x", "[3 1]")）
%     position     ブロック位置 [left top right bottom]

    arguments
        blockPath   (1,1) string
        scriptLines (:,1) string
        dataSizes   (1,1) struct
        position    (1,4) double
    end

    add_block("simulink/User-Defined Functions/MATLAB Function", blockPath, ...
        "Position", position);
    chart = find(sfroot, "-isa", "Stateflow.EMChart", "Path", char(blockPath));
    chart.Script = strjoin(scriptLines, newline);

    names = string(fieldnames(dataSizes));
    for name = names.'
        d = find(chart, "-isa", "Stateflow.Data", "Name", char(name));
        d.Props.Array.Size = dataSizes.(name);
    end
end
