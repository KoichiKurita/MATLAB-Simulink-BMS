classdef DashboardExportTest < matlab.unittest.TestCase
    %DASHBOARDEXPORTTEST ダッシュボード用JSONの出力テスト

    properties
        Folder
    end

    methods (TestMethodSetup)
        function useTemporaryFolder(tc)
            fixture = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            tc.Folder = string(fixture.Folder);
        end
    end

    methods (Test)
        function writesDataAndMeta(tc)
            % REQ-DASH-001: データと生成情報をJSONで出力する
            file = writeDashboardJson("sample", struct("value", [1; 2; 3]), Folder=tc.Folder);
            data = jsondecode(fileread(file));
            tc.verifyEqual(data.value, [1; 2; 3]);
            tc.verifyMatches(string(data.meta.generatedAt), ...
                "^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z$");
            tc.verifyEqual(string(data.meta.release), string(matlabRelease().Release));
        end

        function writesNanAsNull(tc)
            % 測定できなかった値は null とし、不正なJSONにしない
            file = writeDashboardJson("sample", struct("mcdc", NaN), Folder=tc.Folder);
            tc.verifySubstring(fileread(file), '"mcdc":null');
        end
    end
end
