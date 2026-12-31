# Changelog

本プロジェクトの主な変更点を記録します。
形式は [Keep a Changelog](https://keepachangelog.com/ja/1.1.0/)、バージョンは [Semantic Versioning](https://semver.org/lang/ja/) に従います。

## [Unreleased]

## [1.0.0] - 2027-01-01
### Added
- 簡易TARA `data/tara.csv` と、対策・テストの対応チェック、`SECURITY.md` (#15)
- AES-CMACとカウンターによるCANメッセージの認証と、攻撃のシミュレーション `bms.simulateSecureCan` (#16)
- 通信途絶・断線・固着の診断モデル `SensorDiagnostics` と、保護制御につなぐ統合モデル `SafetySystem` (#17)
- 故障注入 `bms.injectFault` と、診断から遮断までのテスト (#17)
- 非機能要件の目標値 `docs/non-functional.md` と、計算時間・複雑度・要求の追跡の自動テスト (#18)

### Changed
- `ProtectionModel` に、診断結果の入力 `DiagCode` を追加 (#17)
- READMEを、成果が最初に伝わる構成に変更 (#18)

### Removed
- 誤って含まれていた `debug.log`

## [0.3.0] - 2026-12-31
### Added
- ビルドタスク `buildfile.m`（check / test / scenarios / export / modelAdvisor / models） (#11)
- GitHub Actions によるCI。静的解析、全テスト、シナリオ、JMAAB規約チェックを自動実行 (#12)
- Dependabot による GitHub Actions の更新確認 (#12)
- テスト結果とシミュレーション結果のJSON出力 `writeDashboardJson` / `exportSimulationData` (#13)
- [検証結果ダッシュボード](https://koichikurita.github.io/MATLAB-Simulink-BMS/)を GitHub Pages で公開 (#14)

### Changed
- mainへのマージに、テストと規約チェックの成功を必須化 (#12)
- 規約チェックは、生成スクリプトから作り直したモデルに対してCIで実行 (#12)

## [0.2.0] - 2026-12-28
### Added
- Stateflowによる保護制御 `ProtectionModel`（デバウンス、ラッチ、警告解除の遅延） (#7)
- パッシブセルバランス制御 `BalanceController`、4セルのパックモデル `PackModel`、閉ループモデル `BalancingSystem` (#8)
- 運転シナリオの一括実行 `runScenarios`、頑健性・境界値・異常系テスト (#9)
- JMAAB規約チェック `runModelAdvisorChecks`（39項目）と結果の記録 `docs/model-advisor.md` (#10)
- モデル画像の出力 `exportModelImages`

### Changed
- SOC推定を反復EKFに変更し、観測ノイズの設定を見直し (#9)
- 全モデルのレイアウト、名前付き定数、説明の注釈をJMAAB規約に合わせて修正 (#10)

### Fixed
- 実際の初期SOCが中〜低域のとき、SOC推定が大きく外れる問題 (#9)

## [0.1.0] - 2026-12-06
### Added
- 2RC等価回路セルモデル `CellModel` と生成スクリプト `buildCellModel` (#2)
- `lsqnonlin` による等価回路パラメータ同定 `bms.identifyParams`、同定用の電流パターン `bms.hppcProfile` (#3)
- EKFによるSOC推定器 `bms.SocEstimator` / `bms.ekfStep` (#4)
- EKF推定モデル `SocEstimatorModel` と統合MILモデル `BmsSystem`（モデル参照） (#5)
- パラメータ化テスト、境界値テスト、エラーIDの検証、テストタグ（`Simulink` / `Slow`） (#6)
- テスト結果（JUnit）とカバレッジ（Cobertura・HTML）を出力する `runTestsWithCoverage` (#6)
- 共通の検証関数 `bms.mustBeSameLength` / `bms.mustBeValidSoc`、検証シナリオ `bms.pulseScenario` (#6)
- デモ図（SOC推定・パラメータ同定）、要求一覧 `docs/requirements.md`

### Changed
- 温度依存の直列抵抗を `bms.seriesResistance` に共通化 (#4)
- MATLAB Function ブロックの生成を `addMatlabFunctionBlock` に共通化 (#5)

[Unreleased]: https://github.com/KoichiKurita/MATLAB-Simulink-BMS/compare/v1.0.0...HEAD
[1.0.0]: https://github.com/KoichiKurita/MATLAB-Simulink-BMS/compare/v0.3.0...v1.0.0
[0.3.0]: https://github.com/KoichiKurita/MATLAB-Simulink-BMS/compare/v0.2.0...v0.3.0
[0.2.0]: https://github.com/KoichiKurita/MATLAB-Simulink-BMS/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/KoichiKurita/MATLAB-Simulink-BMS/releases/tag/v0.1.0
