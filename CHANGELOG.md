# Changelog

本プロジェクトの主な変更点を記録します。
形式は [Keep a Changelog](https://keepachangelog.com/ja/1.1.0/)、バージョンは [Semantic Versioning](https://semver.org/lang/ja/) に従います。

## [Unreleased]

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

[Unreleased]: https://github.com/KoichiKurita/MATLAB-Simulink-BMS/compare/v0.1.0...HEAD
[0.1.0]: https://github.com/KoichiKurita/MATLAB-Simulink-BMS/releases/tag/v0.1.0
