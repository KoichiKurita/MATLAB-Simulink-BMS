classdef TaraTest < matlab.unittest.TestCase
    %TARATEST 脅威分析（TARA）のデータと、対策・テストの対応を検証する

    properties
        Tara
        Root
    end

    methods (TestClassSetup)
        function loadTara(tc)
            tc.Tara = evaluateTara();
            tc.Root = currentProject().RootFolder;
        end
    end

    methods (Test)
        function idsAreUnique(tc)
            tc.verifyNumElements(unique(tc.Tara.Id), height(tc.Tara));
        end

        function highRisksHaveGoalAndControl(tc)
            % REQ-SEC-001: リスク値3以上の脅威は受容せず、目標と対策を定める
            high = tc.Tara(tc.Tara.Risk >= 3, :);
            tc.verifyNotEmpty(high);
            tc.verifyFalse(any(high.Treatment == "受容"));
            tc.verifyFalse(any(high.Goal == "—" | high.Control == "—"));
        end

        function implementedControlsHaveTests(tc)
            % REQ-SEC-001: 「実装済み」の対策には、実在するテストが対応している
            done = tc.Tara(tc.Tara.Status == "実装済み", :);
            tc.verifyNotEmpty(done);
            for k = 1:height(done)
                parts = split(done.Verification(k), "/");
                tc.assertNumElements(parts, 2, done.Id(k));
                file = fullfile(tc.Root, "tests", parts(1) + ".m");
                tc.assertTrue(isfile(file), done.Id(k));
                tc.verifySubstring(fileread(file), char("function " + parts(2) + "("), done.Id(k));
            end
        end

        function reportIsUpToDate(tc)
            % CSVを変えたのに、結果の表を作り直していない状態を検出する
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            expected = generateTaraReport(fullfile(folder, "tara-results.md"));
            actual = fullfile(tc.Root, "docs", "security", "tara-results.md");
            tc.verifyEqual(readlines(actual), readlines(expected), ...
                "generateTaraReport を実行して、結果の表を更新してください。");
        end

        function rejectsInvalidRating(tc)
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            file = fullfile(folder, "invalid.csv");
            writelines(["Id,Impact,Feasibility"; "TS-01,Critical,High"], file);
            tc.verifyError(@() evaluateTara(file), "bms:tara:invalidRating");
        end
    end
end
