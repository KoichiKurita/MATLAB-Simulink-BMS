function ids = jmaabCheckList()
%JMAABCHECKLIST 本プロジェクトで適用する JMAAB v6.0 のチェックIDを返す

    ids = [
        % 命名
        "mathworks.jmaab.ar_0001"       % ファイル名
        "mathworks.jmaab.jc_0201"       % サブシステム名
        "mathworks.jmaab.jc_0211"       % 端子ブロック名
        "mathworks.jmaab.jc_0222"       % 信号名・バス名
        "mathworks.jmaab.jc_0231"       % ブロック名
        "mathworks.jmaab.jc_0241"       % モデルファイル名の長さ
        "mathworks.jmaab.jc_0244"       % 端子名の長さ
        "mathworks.jmaab.jc_0247"       % ブロック名の長さ
        % Simulink：外観・結線
        "mathworks.jmaab.db_0042"       % Inport / Outport の使い方
        "mathworks.jmaab.db_0043"       % フォント
        "mathworks.jmaab.db_0081"       % 未接続の信号・ブロック
        "mathworks.jmaab_v6.db_0032"    % 信号線の結線
        "mathworks.maab.db_0141"        % 信号の流れ
        "mathworks.maab.db_0142"        % ブロック名の位置
        "mathworks.maab.db_0143"        % 階層内のブロック種別
        "mathworks.maab.jc_0061"        % ブロック名の表示
        "mathworks.maab.jc_0081"        % 端子ブロックのアイコン表示
        "mathworks.jmaab.jc_0110"       % ブロックの向き
        "mathworks.jmaab.jc_0603"       % モデルの説明
        "mathworks.jmaab.jc_0604"       % ブロックの影
        % Simulink：演算・パラメータ
        "mathworks.maab.db_0110"        % ブロックパラメータの記述
        "mathworks.jmaab.jc_0121"       % 加減算ブロック
        "mathworks.jmaab.jc_0624"       % Unit Delay の直列接続
        "mathworks.jmaab.jc_0641"       % サンプル時間の設定
        "mathworks.jmaab.jc_0645"       % 調整パラメータの名前付き定数化
        % Stateflow
        "mathworks.jmaab_v6.db_0125"    % ローカルデータ
        "mathworks.jmaab_v6.db_0129"    % 遷移線の外観
        "mathworks.jmaab.db_0137"       % 状態の構成
        "mathworks.jmaab.jc_0501"       % 状態ラベルの書式
        "mathworks.jmaab.jc_0531"       % デフォルト遷移
        "mathworks.jmaab.jc_0700"       % 未使用データ
        "mathworks.jmaab.jc_0702"       % 数値リテラル
        "mathworks.jmaab.jc_0730"       % 状態名の一意性
        "mathworks.jmaab.jc_0731"       % 状態名の書式
        "mathworks.jmaab.jc_0732"       % 状態・データ・イベント名の区別
        "mathworks.jmaab.jc_0733"       % 状態アクションの順序
        "mathworks.jmaab.jc_0751"       % 遷移の後戻り
        "mathworks.jmaab.jc_0752"       % 遷移条件の括弧
        "mathworks.jmaab_v6.jc_0770"    % 遷移ラベルの配置
        ];
end
