# MATLAB-Simulink-BMS

[![CI](https://github.com/KoichiKurita/MATLAB-Simulink-BMS/actions/workflows/ci.yml/badge.svg)](https://github.com/KoichiKurita/MATLAB-Simulink-BMS/actions/workflows/ci.yml)

EV用バッテリー管理システム（BMS）を、MATLAB / Simulink / Stateflow のモデルベース開発で作ったポートフォリオです。
電池モデル、SOC推定、保護制御、故障診断を設計し、要求からテスト、CI、結果の公開までを一貫して行っています。

**[検証結果ダッシュボードを見る](https://koichikurita.github.io/MATLAB-Simulink-BMS/)**（mainの更新のたびに自動で公開）

## 見どころ
| テーマ | 内容 | 結果 |
|---|---|---|
| 状態推定 | 反復EKFによるSOC推定 | 6シナリオで最大誤差 0.07ポイント（300秒以降） |
| 弱点の発見と改善 | 初期SOCによって推定が外れる問題をテストで発見し、アルゴリズムを改善 | 最大誤差 32.4% → 0.28% |
| 保護制御 | Stateflowでデバウンス・ラッチを実装 | 過放電・過充電から0.8秒以内に遮断 |
| 故障診断 | 通信途絶・断線・固着を検知し、安全側に移行 | 故障を判断できてから1.5秒以内に遮断 |
| セキュリティ | 簡易TARA、AES-CMACによるCANメッセージの認証 | 偽造・改ざん・再送の攻撃をすべて拒否 |
| 品質保証 | 47件の要求と182件のテストを対応づけ、CIで自動検証 | JMAAB規約の指摘 0件（9モデル×39項目） |

すべてシミュレーションの結果です。SOC推定は、セルのパラメータが既知で、電圧ノイズが5 mVの条件で評価しています。

## アーキテクチャ
```mermaid
flowchart LR
  CAN[CANフレーム<br/>電流・温度] --> AUTH[認証<br/>MAC・カウンター]
  AUTH -->|認証の結果・測定値| DIAG[故障診断<br/>SensorDiagnostics]
  CELL[電池セル<br/>CellModel] -->|セル電圧| DIAG
  DIAG -->|測定値・診断結果| PROT[保護制御<br/>ProtectionModel]
  PROT --> CT[コンタクタ指令]
  CELL -->|セル電圧| EST[SOC推定<br/>SocEstimatorModel]
  AUTH -->|電流・温度| EST
  EST --> SOC[SOC・不確かさ]
```
図は機能のつながりを表したものです。Simulinkでは、次の3つの統合モデルに分けて検証しています。

| 統合モデル | 検証する内容 | 構成するモデル |
|---|---|---|
| `BmsSystem` | SOC推定の精度 | `CellModel`、`SocEstimatorModel` |
| `SafetySystem` | 故障診断から遮断まで | `SensorDiagnostics`、`ProtectionModel` |
| `BalancingSystem` | セルバランスの閉ループ | `PackModel`、`BalanceController` |

### 設計の判断
| 判断 | 理由 |
|---|---|
| アルゴリズムはm関数で書き、Simulinkから同じ関数を呼び出す | 単体テストを高速に実行でき、モデルとの一致もバックツーバックテストで確認できる |
| モデルをすべてスクリプト（`scripts/build*.m`）から生成する | バイナリの `.slx` でも、変更をコードとしてレビューし、再現できる |
| 状態遷移だけにStateflowを使う | 時間を含む条件が図で読め、しきい値の計算と分けてテストできる |
| 外部からの要求だけでは危険な状態に移行させない | リセットなどの要求が偽装されても、BMS自身の測定値で安全を確認できる |

**故障診断と保護制御 `SafetySystem`**

![SafetySystem](docs/images/model_SafetySystem.png)

**保護制御のStateflowチャート**

![ProtectionLogic](docs/images/chart_ProtectionLogic.png)

一瞬のノイズで遮断しない「デバウンス」、異常の確定後に勝手に復帰しない「ラッチ」、警告の出たり消えたりを防ぐ「解除の遅延」を実装しています。

<details>
<summary>SOC推定の統合モデル BmsSystem を見る</summary>

![BmsSystem](docs/images/model_BmsSystem.png)

</details>

## 結果
### SOC推定と、見つけた弱点の改善
初期SOC誤差20%・電圧センサーノイズ5 mVの条件で、推定値が真値に収束する様子です。

![SOC推定結果](docs/images/soc_estimation.png)

初期SOCを変えて試すと、当初のEKFは、実際のSOCが中〜低域のときに大きく外れました。OCV-SOC特性の非線形性により、最初の補正が不正確なまま、推定の不確かさだけが小さくなることが原因でした。
観測のたびに線形化をやり直す**反復EKF**に変え、観測ノイズの設定にモデル誤差を見込むことで、初期SOC 10〜98%の全域で誤差1%以内に改善しました。

![EKFの頑健性](docs/images/ekf_robustness.png)

<details>
<summary>運転シナリオ別の結果を見る（300秒以降）</summary>

| シナリオ | 最大誤差 [%] | RMSE [%] |
|---|---|---|
| 休止 | 0.043 | 0.028 |
| 1C定電流放電 | 0.037 | 0.018 |
| パルス放電 | 0.022 | 0.007 |
| 市街地走行を模した加減速 | 0.068 | 0.045 |
| 低温（-10 °C） | 0.039 | 0.013 |
| 高温（45 °C） | 0.052 | 0.028 |

</details>

### 故障診断とフェイルセーフ
センサーと通信に故障を注入し、診断から遮断までを検証しました。診断がないと通信途絶とセンサー固着を見逃しますが、診断があれば安全側に移行できます（[詳細](docs/fault-injection.md)）。

![故障注入の結果](docs/images/fault_injection.png)

### CANメッセージの認証
AUTOSAR SecOC を参考に、電流・温度のメッセージへAES-CMACの認証コードとカウンターを付けました。認証がないと再送攻撃によって過電流を見逃しますが、認証があれば攻撃中も正しい測定値で検知できます（[詳細](docs/security/secure-can.md)）。

![CANメッセージの認証](docs/images/secure_can.png)

### パラメータ同定
HPPC風のパルス試験データ（電圧ノイズ5 mV）から、`lsqnonlin` で等価回路のパラメータを推定した結果です。

![パラメータ同定結果](docs/images/param_identification.png)

### セルバランス
4セルのSOCのばらつき（3%）を、電圧の高いセルを抵抗で放電してそろえた結果です。

![セルバランス結果](docs/images/cell_balancing.png)

## 品質保証
PRごとにGitHub Actionsで次の項目を確認し、1つでも失敗するとmainにマージできません。

| 項目 | 内容 |
|---|---|
| 静的解析 | Code Analyzer の警告ゼロ |
| テスト | 単体、バックツーバック、統合、シナリオ、故障注入、境界値 |
| 要求の追跡 | 要求一覧に書かれたテストが実在し、テスト内の要求IDが一覧にあること |
| 性能・保守性 | 1周期の計算時間、関数の複雑度 |
| モデリング規約 | JMAAB規約の39項目を全モデルに適用（[詳細](docs/model-advisor.md)） |

`bms` パッケージのカバレッジ（関数・ステートメント・判定・条件・MC/DC）は、CIで測定し、ダッシュボードに公開しています。

| 文書 | 内容 |
|---|---|
| [要求一覧](docs/requirements.md) | 要求と、対応するテスト |
| [非機能要件](docs/non-functional.md) | 精度・安全性・性能・保守性などの目標値 |
| [故障診断と故障注入テスト](docs/fault-injection.md) | 診断の方法、結果、限界 |
| [脅威分析（簡易TARA）](docs/security/tara.md) | ISO/SAE 21434 を参考にした9件の脅威の評価（[結果](docs/security/tara-results.md)） |
| [CANメッセージの認証](docs/security/secure-can.md) | フレームの構成、設計の判断、残る課題 |

## 動かし方
必要な製品：MATLAB、Simulink、Stateflow、Optimization Toolbox（R2026bで確認）。規約チェックには Simulink Check、判定・条件・MC/DC のカバレッジには MATLAB Test も必要です。

```matlab
openProject("MATLAB-Simulink-BMS.prj");
buildtool                   % 静的解析と全テスト
buildtool models            % 全モデルをスクリプトから作り直す
buildtool scenarios         % 6シナリオのSOC推定精度
buildtool modelAdvisor      % JMAAB規約チェック
measureStepTime()           % 1周期分の計算時間
```

<details>
<summary>図を作り直すデモと、テストの部分実行</summary>

```matlab
demoSocEstimation           % SOC推定
demoEkfRobustness           % EKFの改善前後の比較
demoFaultInjection          % 故障注入
demoSecureCan               % CANへの攻撃と認証
demoParamIdentification     % パラメータ同定
demoCellBalancing           % セルバランス

runTestsWithCoverage(ExcludeTags=["Simulink" "Slow"]);   % m関数の単体テストだけを素早く実行
```

</details>

## フォルダ構成
| パス | 内容 |
|---|---|
| `+bms/` | アルゴリズム（MATLABパッケージ） |
| `models/` | Simulink / Stateflow モデル |
| `scripts/` | モデル生成、シナリオ実行、デモ、レポート出力 |
| `tests/` | matlab.unittest のテスト |
| `data/` | 脅威分析のデータ |
| `docs/` | 要求、設計、検証結果 |
| `web/` | ダッシュボード（GitHub Pages） |

## 限界と今後の課題
- 実際の電池データでの検証と、劣化（容量の低下・抵抗の増加）への対応
- Cコードの生成と、マイコン上での処理時間の測定
- 小さな電流センサー誤差の推定と、固着診断の適用範囲の拡大

## 開発の記録
- [x] Phase 0: 環境構築
- [x] Phase 1: プラント＋EKF（MIL） — [v0.1.0](https://github.com/KoichiKurita/MATLAB-Simulink-BMS/releases/tag/v0.1.0)
- [x] Phase 2: 保護制御＋テスト — [v0.2.0](https://github.com/KoichiKurita/MATLAB-Simulink-BMS/releases/tag/v0.2.0)
- [x] Phase 3: CI＋ダッシュボード公開 — [v0.3.0](https://github.com/KoichiKurita/MATLAB-Simulink-BMS/releases/tag/v0.3.0)
- [x] Phase 4: セキュリティ・故障注入 — [v1.0.0](https://github.com/KoichiKurita/MATLAB-Simulink-BMS/releases/tag/v1.0.0)

開発の進め方は [CONTRIBUTING.md](CONTRIBUTING.md)、変更の履歴は [CHANGELOG.md](CHANGELOG.md) を参照してください。

## ライセンス
MIT
