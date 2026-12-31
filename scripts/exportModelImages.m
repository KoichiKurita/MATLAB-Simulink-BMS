function exportModelImages()
%EXPORTMODELIMAGES モデルとStateflowチャートの画像を docs/images に出力する

    outDir = fullfile(currentProject().RootFolder, "docs", "images");

    for mdl = ["CellModel" "SocEstimatorModel" "ProtectionModel" "BmsSystem" ...
            "BalanceController" "PackModel" "BalancingSystem" "SensorDiagnostics" "SafetySystem"]
        load_system(mdl);
        print("-s" + mdl, "-dpng", "-r150", fullfile(outDir, "model_" + mdl + ".png"));
    end

    sfprint('ProtectionModel/ProtectionLogic', 'png', ...
        char(fullfile(outDir, "chart_ProtectionLogic.png")));
end
