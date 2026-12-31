classdef NonFunctionalTest < matlab.unittest.TestCase
    %NONFUNCTIONALTEST 非機能要件（性能・保守性）の目標値を検証する

    properties (Constant)
        MaxLoadRatio  = 0.2    % 制御周期に対する計算時間の上限
        MaxComplexity = 10     % 関数1つあたりの循環的複雑度の上限
    end

    properties
        Files    % bms パッケージの全ファイル
    end

    methods (TestClassSetup)
        function listFiles(tc)
            d = dir(fullfile(currentProject().RootFolder, "+bms", "*.m"));
            tc.Files = fullfile(string({d.folder}), string({d.name}));
            tc.assertNotEmpty(tc.Files);
        end
    end

    methods (Test)
        function stepTimeWithinBudget(tc)
            % REQ-NFR-005: 1周期分の計算が、制御周期（100 ms）の20%以内に終わる
            result = measureStepTime();
            tc.log(1, sprintf("1周期の計算時間: 中央値 %.2f ms、95%% %.2f ms、最大 %.2f ms", ...
                result.MedianMs, result.P95Ms, result.MaxMs));
            tc.verifyLessThanOrEqual(result.MedianMs, tc.MaxLoadRatio * result.PeriodMs);
        end

        function functionsStaySimple(tc)
            % REQ-NFR-006: すべての関数の循環的複雑度が10以下
            for file = tc.Files
                info = checkcode(char(file), "-cyc", "-id", "-struct");
                messages = string({info.message});
                messages = messages(string({info.id}) == "CABE" | contains(messages, "McCabe"));
                tc.assertNotEmpty(messages, file);
                for message = messages
                    % 関数名に含まれる数字を除いてから、複雑度の値を取り出す
                    digits = regexp(regexprep(message, "'[^']*'", ""), "\d+", "match");
                    tc.assertNotEmpty(digits, message);
                    tc.verifyLessThanOrEqual(double(digits(end)), tc.MaxComplexity, message);
                end
            end
        end

        function everyFileHasHelp(tc)
            % REQ-NFR-006: 先頭のコメントに、ファイル名と説明がある（help で表示できる）
            for file = tc.Files
                [~, name] = fileparts(file);
                lines = strip(readlines(file));
                tc.verifyTrue(startsWith(lines(2), "%" + upper(name) + " "), file);
            end
        end
    end
end
