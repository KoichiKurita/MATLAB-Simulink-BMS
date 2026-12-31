# MATLAB-Simulink-BMS

[![CI](https://github.com/KoichiKurita/MATLAB-Simulink-BMS/actions/workflows/ci.yml/badge.svg)](https://github.com/KoichiKurita/MATLAB-Simulink-BMS/actions/workflows/ci.yml)

**[検証結果ダッシュボードを見る](https://koichikurita.github.io/MATLAB-Simulink-BMS/)** — テスト結果、SOC推定、保護制御、セルバランスの検証結果を、mainの更新のたびに自動で公開しています。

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

## 動かし方
```matlab
openProject("MATLAB-Simulink-BMS.prj");
buildBmsSystem();                 % モデルを生成（CellModel / SocEstimatorModel / BmsSystem）
open_system("BmsSystem")
runTestsWithCoverage();           % 全テストとカバレッジ
demoSocEstimation                 % SOC推定のデモ図を docs/images に出力
demoParamIdentification           % パラメータ同定のデモ図を docs/images に出力
buildBalancingModels();           % セルバランスの3モデルを生成
demoCellBalancing                 % セルバランスのデモ図を docs/images に出力
runScenarios()                    % 6シナリオを一括実行し、推定精度を表示
demoEkfRobustness                 % EKFの改善前後を比較
demoSecureCan                     % CANへの攻撃と、メッセージ認証の効果を比較
buildSafetyModels();              % 故障診断とフェイルセーフの2モデルを生成
demoFaultInjection                % 故障注入に対するコンタクタの動作を確認
```


## テスト
| 種類 | 内容 | タグ |
|---|---|---|
| 単体テスト | m関数・クラスの動作、境界値、エラーID（パラメータ化テストを含む） | なし |
| バックツーバックテスト | Simulinkモデルとm関数の参照実装の出力一致 | `Simulink` |
| システムテスト | 統合モデル `BmsSystem` での推定精度 | `Simulink` |
| パラメータ同定テスト | 最適化による同定の精度（実行に時間がかかる） | `Slow` |
| シナリオ・異常系テスト | 運転シナリオ、過放電・過充電、初期SOC・ノイズ・電流誤差への頑健性、境界値 | 一部 `Simulink` |

```matlab
runTestsWithCoverage();                                 % 全テスト＋カバレッジ
runTestsWithCoverage(ExcludeTags=["Simulink" "Slow"]);  % m関数の単体テストだけを素早く実行
```
結果は `reports/` に出力されます（JUnit形式のテスト結果、Cobertura形式のカバレッジ、HTMLレポート）。
`bms` パッケージのカバレッジは、関数・ステートメント・判定・条件・MC/DC のすべてで100%です。

### ビルドタスク
静的解析からテストまでを、MATLABのビルドツールでまとめて実行できます。

```matlab
buildtool                 % 静的解析と全テスト
buildtool scenarios       % シナリオの一括実行
buildtool modelAdvisor    % JMAAB規約チェック（Simulink Check が必要）
buildtool export          % ダッシュボード用のデータをJSONで出力
```

### モデリング規約チェック
JMAAB規約の39項目を全9モデルに適用し、見つかった10件の指摘をすべて修正しました（[詳細](docs/model-advisor.md)）。

```matlab
runModelAdvisorChecks();   % Simulink Check が必要
```

## アーキテクチャ
コンポーネントごとにモデルを分け、統合モデルからモデル参照で組み合わせています。各モデルはスクリプト（`scripts/build*.m`）から生成するため、構造の再現と差分レビューができます。

```mermaid
flowchart LR
  IN[電流・温度] --> P[Plant<br/>CellModel]
  P -->|端子電圧| S((+))
  N[電圧センサーノイズ] --> S
  S -->|電圧測定値| E[Estimator<br/>SocEstimatorModel]
  IN --> E
  E --> OUT[SOC推定値・σ]
```

| モデル | 役割 | 中身 |
|---|---|---|
| `CellModel` | プラント（2RC等価回路セル） | `bms.cellModelStep` |
| `SocEstimatorModel` | EKFによるSOC推定 | `bms.ekfStep` |
| `ProtectionModel` | 保護制御（過電圧・低電圧・過電流・温度） | `bms.evaluateProtection`＋Stateflow |
| `BmsSystem` | 統合MIL環境 | 上記2モデルのモデル参照＋センサーノイズ |
| `PackModel` | 直列4セルのパック（放電抵抗つき） | `bms.packModelStep` |
| `BalanceController` | パッシブセルバランス制御 | `bms.balanceControl` |
| `BalancingSystem` | セルバランスの閉ループ環境 | 上記2モデルのモデル参照 |
| `SensorDiagnostics` | センサー・通信の故障診断（途絶・断線・固着） | `bms.diagnoseSensors` |
| `SafetySystem` | 故障診断と保護制御の統合環境 | `SensorDiagnostics` と `ProtectionModel` のモデル参照 |

アルゴリズムはm関数として実装・単体テストし、同じ関数をSimulinkのMATLAB Functionブロックから呼び出しています。m関数とSimulinkモデルの出力一致はバックツーバックテストで確認しています。

**統合モデル `BmsSystem`**

![BmsSystem](docs/images/model_BmsSystem.png)

**保護制御のStateflowチャート**

![ProtectionLogic](docs/images/chart_ProtectionLogic.png)

### 保護制御の状態遷移（Stateflow）
```mermaid
stateDiagram-v2
  [*] --> Normal
  Normal --> Fault: 異常が0.5秒継続
  Normal --> Warning: 警告が0.2秒継続
  Warning --> Fault: 異常が0.5秒継続
  Warning --> Normal: 警告の解消が1秒継続
  Fault --> Normal: リセット かつ 正常
```
一瞬のノイズでは遮断しない「デバウンス」、異常確定後に勝手に復帰しない「ラッチ」、警告の出たり消えたりを防ぐ「解除の遅延」を、Stateflowの時相論理（`duration`）で実装しています。

## 結果
### EKFによるSOC推定
初期SOC誤差20%・電圧センサーノイズ5 mVの条件で、推定値が真値に収束する様子です（`scripts/demoSocEstimation.m` で生成）。

### シナリオテストで見つけた弱点と改善
初期SOCを変えて試したところ、当初のEKFは、実際のSOCが中〜低域のときに大きく外れることが分かりました。OCV-SOC特性の非線形性により、最初の補正が不正確なまま、推定の不確かさだけが小さくなることが原因でした。

観測のたびに線形化をやり直す**反復EKF**に変え、観測ノイズの設定にモデル誤差を見込むことで、初期SOC 10〜98%の全域で誤差1%以内に改善しました（`scripts/demoEkfRobustness.m` で生成）。

![EKFの頑健性](docs/images/ekf_robustness.png)

統合モデル `BmsSystem` での運転シナリオ別の結果（300秒以降）：

| シナリオ | 最大誤差 [%] | RMSE [%] |
|---|---|---|
| 休止 | 0.043 | 0.028 |
| 1C定電流放電 | 0.037 | 0.018 |
| パルス放電 | 0.022 | 0.007 |
| 市街地走行を模した加減速 | 0.068 | 0.045 |
| 低温（-10 °C） | 0.039 | 0.013 |
| 高温（45 °C） | 0.052 | 0.028 |

セルのパラメータが既知で、電圧ノイズが5 mVのシミュレーション上の値です。

### パラメータ同定
HPPC風のパルス試験データ（電圧ノイズ5 mV）から、`lsqnonlin` で等価回路パラメータを推定した結果です（`scripts/demoParamIdentification.m` で生成）。

![パラメータ同定結果](docs/images/param_identification.png)

![SOC推定結果](docs/images/soc_estimation.png)

### セルバランス
4セルのSOCのばらつき（3%）を、電圧の高いセルを抵抗で放電してそろえた結果です（`scripts/demoCellBalancing.m` で生成）。

![セルバランス結果](docs/images/cell_balancing.png)

## セキュリティ
ISO/SAE 21434 を参考に簡易TARAを行い、9件の脅威を評価しました。リスク値3以上の脅威には目標と対策を定め、対策とテストの対応をCIで確認しています。

- [脅威分析の方法と前提](docs/security/tara.md)
- [結果の一覧](docs/security/tara-results.md)
- [CANメッセージの認証](docs/security/secure-can.md)

### CANメッセージの認証
AUTOSAR SecOC を参考に、電流・温度のメッセージへAES-CMACの認証コードとカウンターを付けました。認証がないと、再送攻撃によって過電流を見逃しますが、認証があれば攻撃中も正しい測定値で検知できます（`scripts/demoSecureCan.m` で生成）。

![CANメッセージの認証](docs/images/secure_can.png)

## 故障注入テスト
センサーと通信に故障を注入し、診断から遮断までを検証しました。診断がないと通信途絶とセンサー固着を見逃しますが、診断があれば、故障を判断できる状態になってから1.5秒以内にコンタクタを開きます（[詳細](docs/fault-injection.md)）。

![故障注入の結果](docs/images/fault_injection.png)

## ロードマップ
- [x] Phase 0: 環境構築
- [x] Phase 1: プラント＋EKF（MIL） — [v0.1.0](https://github.com/KoichiKurita/MATLAB-Simulink-BMS/releases/tag/v0.1.0)
- [x] Phase 2: 保護制御＋テスト — [v0.2.0](https://github.com/KoichiKurita/MATLAB-Simulink-BMS/releases/tag/v0.2.0)
- [x] Phase 3: CI＋ダッシュボード公開 — [v0.3.0](https://github.com/KoichiKurita/MATLAB-Simulink-BMS/releases/tag/v0.3.0)
- [ ] Phase 4: セキュリティ・故障注入

## 開発ルール
[CONTRIBUTING.md](CONTRIBUTING.md) を参照してください。

## ライセンス
MIT
