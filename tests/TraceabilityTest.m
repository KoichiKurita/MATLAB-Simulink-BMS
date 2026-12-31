classdef TraceabilityTest < matlab.unittest.TestCase
    %TRACEABILITYTEST 要求一覧（docs/requirements.md）とテストの対応を検証する

    properties
        TestFolder
        Ids        % 要求ID
        Methods    % 各要求の「検証方法」の欄
    end

    methods (TestClassSetup)
        function readRequirements(tc)
            root = currentProject().RootFolder;
            tc.TestFolder = fullfile(root, "tests");
            lines = readlines(fullfile(root, "docs", "requirements.md"));
            lines = lines(startsWith(lines, "| REQ-"));
            tc.assertNotEmpty(lines);
            columns = split(lines, "|");       % 各行が要求、2列目がID、4列目が検証方法
            tc.Ids = strip(columns(:, 2));
            tc.Methods = columns(:, 4);
        end
    end

    methods (Test)
        function idsAreUnique(tc)
            % REQ-NFR-007
            tc.verifyNumElements(unique(tc.Ids), numel(tc.Ids));
        end

        function listedTestsExist(tc)
            % REQ-NFR-007: 検証方法に書かれたテストが実在する
            % `クラス名/メソッド名` のあとに続く `メソッド名` は、同じクラスのものとして扱う
            count = 0;
            for k = 1:numel(tc.Ids)
                className = "";
                for name = extractCode(tc.Methods(k))
                    parts = split(name, "/");
                    if numel(parts) == 2 && endsWith(parts(1), "Test")
                        className = parts(1);
                    end
                    if className == ""
                        continue               % 関数名やファイル名など、テスト以外の記述
                    end
                    file = fullfile(tc.TestFolder, className + ".m");
                    tc.assertTrue(isfile(file), tc.Ids(k) + ": " + name);
                    tc.verifySubstring(string(fileread(file)), "function " + parts(end) + "(", ...
                        tc.Ids(k) + ": " + name);
                    count = count + 1;
                end
            end
            tc.verifyGreaterThan(count, 0);
        end

        function idsInTestsAreDefined(tc)
            % REQ-NFR-007: テストのコメントにある要求IDが、要求一覧に載っている
            files = dir(fullfile(tc.TestFolder, "*.m"));
            for k = 1:numel(files)
                text = string(fileread(fullfile(files(k).folder, files(k).name)));
                used = regexp(text, "REQ-[A-Z]+-\d{3}", "match");
                tc.verifyEmpty(setdiff(used, tc.Ids), files(k).name);
            end
        end
    end
end

function names = extractCode(text)
    % バッククォートで囲まれた部分を、行ベクトルで取り出す
    names = erase(regexp(text, "`[^`]+`", "match"), "`");
end
