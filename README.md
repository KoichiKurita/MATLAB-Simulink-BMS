# MATLAB-Simulink-BMS

EV用バッテリー管理システム（BMS）のモデルベース開発ポートフォリオです。
電池セルモデル・EKFによるSOC推定・Stateflowによる保護制御を、MIL検証からCIでの自動テスト、Webダッシュボード公開まで一貫して扱います。

## 構成
| パス | 内容 |
|---|---|
| `+bms/` | MATLABパッケージ（推定・同定・後処理のm関数／クラス） |
| `models/` | Simulink / Stateflow モデル |
| `data/` | パラメータ・データディクショナリ・走行パターン |
| `scripts/` | シナリオ実行・モデル生成スクリプト |
| `tests/` | matlab.unittest テスト |
| `docs/` | 要求・設計・TARA などのドキュメント |
| `web/` | シミュレーション結果ダッシュボード（GitHub Pages） |

## 開発環境
- MATLAB / Simulink（最新リリース）, Stateflow, Optimization Toolbox, Statistics and Machine Learning Toolbox
- VS Code + MATLAB拡張, Git Bash, GitHub CLI

## ロードマップ
- [ ] Phase 0: 環境構築
- [ ] Phase 1: プラント＋EKF（MIL）
- [ ] Phase 2: 保護制御＋テスト
- [ ] Phase 3: CI＋ダッシュボード公開
- [ ] Phase 4: セキュリティ・故障注入

## 開発ルール
[CONTRIBUTING.md](CONTRIBUTING.md) を参照してください。

## ライセンス
MIT
