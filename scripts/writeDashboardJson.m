function file = writeDashboardJson(name, data, opts)
%WRITEDASHBOARDJSON ダッシュボード用のデータをJSONで出力する
%   file = writeDashboardJson(name, data) は reports/dashboard/<name>.json を作る。
%   生成日時・コミット・MATLABのリリースを meta に加える。NaN は null になる。

    arguments
        name (1,1) string
        data (1,1) struct
        opts.Folder (1,1) string = fullfile(currentProject().RootFolder, "reports", "dashboard")
    end

    if ~isfolder(opts.Folder)
        mkdir(opts.Folder);
    end

    data.meta.generatedAt = string(datetime("now", TimeZone="UTC", ...
        Format="yyyy-MM-dd'T'HH:mm:ss'Z'"));
    data.meta.commit  = string(getenv("GITHUB_SHA"));   % CI以外では空文字
    data.meta.release = string(matlabRelease().Release);

    file = fullfile(opts.Folder, name + ".json");
    writelines(jsonencode(data), file);
end
