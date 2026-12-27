function addModelDescription(mdl, inputText, descriptionText, outputText, position)
%ADDMODELDESCRIPTION モデルに説明の注釈を追加する（JMAAB jc_0603）
%   position は注釈の左上の座標 [left top]

    arguments
        mdl             (1,1) string
        inputText       (1,1) string
        descriptionText (1,1) string
        outputText      (1,1) string
        position        (1,2) double
    end

    txt = strjoin(["Input: " + inputText, ...
        "Description: " + descriptionText, "Output: " + outputText], newline);
    note = Simulink.Annotation(char(mdl), char(txt));
    note.HorizontalAlignment = "left";
    note.Position = [position, position + [400 50]];
end
