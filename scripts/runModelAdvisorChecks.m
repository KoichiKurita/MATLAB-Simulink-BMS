function details = runModelAdvisorChecks(opts)
%RUNMODELADVISORCHECKS 全モデルに JMAAB 規約チェックを実行する
%   details = runModelAdvisorChecks() は、チェックごとの結果を table で返し、
%   HTMLレポートを reports/model-advisor/ に出力する。
%
%   名前と値の引数:
%     Models  対象モデル名（既定: 全9モデル）

    arguments
        opts.Models (1,:) string = ["CellModel" "SocEstimatorModel" "ProtectionModel" "BmsSystem" ...
            "BalanceController" "PackModel" "BalancingSystem" "SensorDiagnostics" "SafetySystem"]
    end

    root = currentProject().RootFolder;
    reportDir = fullfile(root, "reports", "model-advisor");
    if ~isfolder(reportDir)
        mkdir(reportDir);
    end

    ids = cellstr(jmaabCheckList());
    parts = cell(numel(opts.Models), 1);
    for k = 1:numel(opts.Models)
        mdl = opts.Models(k);
        load_system(mdl);
        res = ModelAdvisor.run({char(mdl)}, ids, "Force", "On", ...
            "DisplayResults", "None", "ReportFormat", "html", ...
            "ReportPath", char(reportDir), "ReportName", char(mdl));
        parts{k} = toTable(mdl, res{1});
    end
    details = vertcat(parts{:});

    disp(groupsummary(details, ["Model" "Status"]));
    disp(details(~ismember(details.Status, ["Passed" "Information"]), :));
end

function t = toTable(mdl, sysResult)
    % プロパティ名の表記差に備える
    if isprop(sysResult, "CheckResults")
        checks = sysResult.CheckResults;
    else
        checks = sysResult.CheckResultObjs;
    end
    if ~iscell(checks)
        checks = num2cell(checks);
    end
    checks = checks(:);

    Model     = repmat(mdl, numel(checks), 1);
    CheckID   = cellfun(@(c) string(c.CheckID), checks);
    CheckName = cellfun(@(c) string(c.CheckName), checks);
    Status    = cellfun(@(c) string(c.Status), checks);
    t = table(Model, CheckID, CheckName, Status);
end
