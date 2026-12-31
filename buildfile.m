function plan = buildfile
%BUILDFILE ビルドタスクの定義（buildtool で実行する）
%   buildtool               既定のタスク（check と test）
%   buildtool scenarios     シナリオの一括実行
%   buildtool export        ダッシュボード用のシミュレーション結果をJSONで出力
%   buildtool modelAdvisor  JMAAB規約チェック（Simulink Check が必要）
%   buildtool models        全モデルの再生成

    import matlab.buildtool.tasks.CodeIssuesTask

    openBmsProject();
    plan = buildplan(localfunctions);

    plan("check") = CodeIssuesTask(["+bms" "scripts" "tests" "buildfile.m"], ...
        Description="コードの静的解析", WarningThreshold=0);
    plan("test").Dependencies = "check";
    plan.DefaultTasks = ["check" "test"];
end

function testTask(~)
% 全テストを実行し、結果とカバレッジを reports/ に出力する
    results = runTestsWithCoverage();
    assertSuccess(results);
end

function scenariosTask(~)
% 全シナリオを実行し、推定誤差が1%以内であることを確認する
    summary = runScenarios();
    disp(summary);
    writetable(summary, fullfile(reportFolder(), "scenarios.csv"));
    assert(all(summary.MaxErrorPct <= 1), "bms:build:scenarioFailed", ...
        "推定誤差が1%%を超えたシナリオがあります。");
end

function modelAdvisorTask(~)
% 全モデルにJMAAB規約チェックを実行し、指摘がないことを確認する
    details = runModelAdvisorChecks();
    writetable(details, fullfile(reportFolder(), "model-advisor.csv"));
    writeDashboardJson("model-advisor", struct( ...
        "models", numel(unique(details.Model)), "checks", height(details), ...
        "issues", nnz(~ismember(details.Status, ["Passed" "Information"]))));
    assert(all(ismember(details.Status, ["Passed" "Information"])), ...
        "bms:build:modelAdvisorFailed", "モデリング規約の指摘があります。");
end

function exportTask(~)
% ダッシュボード用のシミュレーション結果をJSONで出力する
    exportSimulationData();
end

function modelsTask(~)
% 全モデルを生成スクリプトから作り直す
    buildCellModel();
    buildSocEstimatorModel();
    buildProtectionModel();
    buildSafetyModels();
    buildBmsSystem();
    buildBalancingModels();
end

function openBmsProject()
    % パスを通すため、プロジェクトが開いていなければ開く
    root = string(fileparts(mfilename("fullpath")));
    proj = matlab.project.rootProject;
    if isempty(proj) || proj.RootFolder ~= root
        openProject(root);
    end
end

function folder = reportFolder()
    folder = fullfile(currentProject().RootFolder, "reports");
    if ~isfolder(folder)
        mkdir(folder);
    end
end
