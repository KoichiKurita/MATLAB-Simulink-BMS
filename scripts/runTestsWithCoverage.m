function results = runTestsWithCoverage(opts)
%RUNTESTSWITHCOVERAGE テストを実行し、テスト結果とカバレッジレポートを出力する
%   results = runTestsWithCoverage() は tests 以下の全テストを実行し、reports/ に
%   次を出力する（reports/ は .gitignore 済み）。
%     reports/test-results.xml      JUnit形式のテスト結果（CIで利用）
%     reports/coverage.xml          Cobertura形式のカバレッジ（CIで利用）
%     reports/coverage/index.html   HTMLのカバレッジレポート
%
%   名前と値の引数:
%     ExcludeTags  除外するテストタグ（例: ["Simulink" "Slow"]、既定: なし）

    arguments
        opts.ExcludeTags (1,:) string = string.empty
    end

    import matlab.unittest.TestRunner
    import matlab.unittest.TestSuite
    import matlab.unittest.selectors.HasTag
    import matlab.unittest.plugins.XMLPlugin
    import matlab.unittest.plugins.CodeCoveragePlugin
    import matlab.unittest.plugins.codecoverage.CoberturaFormat
    import matlab.unittest.plugins.codecoverage.CoverageReport
    import matlab.unittest.plugins.codecoverage.CoverageResult

    root = currentProject().RootFolder;
    reportDir = fullfile(root, "reports");
    if ~isfolder(reportDir)
        mkdir(reportDir);
    end

    suite = TestSuite.fromFolder(fullfile(root, "tests"));
    for tag = opts.ExcludeTags
        suite = suite.selectIf(~HasTag(tag));
    end

    runner = TestRunner.withTextOutput;
    runner.addPlugin(XMLPlugin.producingJUnitFormat(fullfile(reportDir, "test-results.xml")));
    coverage = CoverageResult;
    runner.addPlugin(CodeCoveragePlugin.forPackage("bms", "Producing", [ ...
        CoberturaFormat(fullfile(reportDir, "coverage.xml")), ...
        CoverageReport(fullfile(reportDir, "coverage")), ...
        coverage]));

    results = runner.run(suite);

    fprintf("\n合格 %d / 失敗 %d / 未完了 %d（合計 %d 件）\n", ...
        nnz([results.Passed]), nnz([results.Failed]), nnz([results.Incomplete]), numel(results));
    
    data.total     = numel(results);
    data.passed    = nnz([results.Passed]);
    data.failed    = nnz([results.Failed]);
    data.durationS = round(sum([results.Duration]), 1);
    for metric = ["function" "statement" "decision" "condition" "mcdc"]
        data.coverage.(metric) = coveragePct(coverage.Result, metric);
    end
    writeDashboardJson("tests", data);
end

function pct = coveragePct(result, metric)
    % カバレッジ率 [%]。MATLAB Test がなく測定できない指標は NaN とする
    pct = NaN;
    try
        counts = sum(coverageSummary(result, metric), 1);
    catch
        return
    end
    if numel(counts) == 2 && counts(2) > 0
        pct = round(100 * counts(1) / counts(2), 2);
    end
end
