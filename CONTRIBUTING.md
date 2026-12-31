# 開発ルール

## ブランチ戦略（GitHub Flow）
- `main`：常に動作する状態。直接pushは禁止（ブランチ保護あり）
- 作業ブランチ：`<種別>/<Issue番号>-<概要>` を main から作成
  - 例：`feature/3-ekf-estimator`, `fix/12-soc-overflow`, `docs/20-tara`, `ci/14-setup-matlab`
- PRは **Squash merge**。本文に `Closes #<Issue番号>` を書く。マージ後はブランチを自動削除

## コミットメッセージ（Conventional Commits）
`feat:` / `fix:` / `docs:` / `test:` / `refactor:` / `ci:` / `chore:`
例：`feat(ekf): SOC推定の予測ステップを実装 (#3)`

## タグ（SemVer）
- 各Phaseの完了時に `v0.<Phase番号>.0` を付ける（Phase1完了 → `v0.1.0`）
- 最後のPhase4の完了時は、公開版として `v1.0.0` を付ける

## チェック項目
- `buildtool` が成功する（静的解析と全テスト）
- `runTestsWithCoverage()` がすべて通り、`bms` パッケージの行カバレッジが90%以上
- Code Analyzer の警告ゼロ
- モデルを変更したら `runModelAdvisorChecks()` を実行し、指摘がないことを確認
