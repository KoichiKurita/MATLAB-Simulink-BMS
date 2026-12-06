# 要求一覧

## セルモデル（Issue #2）
| ID | 要求 | 検証方法 |
|---|---|---|
| REQ-CELL-001 | 電流積算（クーロンカウント）でSOCを計算する | `CellModelTest/coulombCounting` |
| REQ-CELL-002 | 休止時の端子電圧はOCV-SOC特性に一致する | `CellModelTest/restKeepsOcv` |
| REQ-CELL-003 | 直列抵抗は温度に依存し、低温ほど大きい | `CellModelTest/lowTemperatureIncreasesDrop` |
| REQ-CELL-004 | Simulinkモデルと参照実装（m関数）の出力が一致する | `CellModelTest/simulinkMatchesReference` |
| REQ-CELL-005 | 固定ステップ 0.1 s の離散モデルとして動作する | `buildCellModel` のソルバー設定（レビュー） |

## SOC推定（Issue #4）
| ID | 要求 | 検証方法 |
|---|---|---|
| REQ-EKF-001 | 初期SOC誤差20%から300秒以内に推定誤差2%以内へ収束する | `SocEstimatorTest/convergesFromWrongInitialSoc` |
| REQ-EKF-002 | 誤差共分散が対称正定値を保つ（Joseph形式で更新） | `SocEstimatorTest/covarianceStaysSymmetricPositiveDefinite` |
| REQ-EKF-003 | 収束後の推定誤差RMSEが1%以下 | `SocEstimatorTest/rmseAfterConvergence` |
| REQ-EKF-004 | Simulinkモデルと参照実装（m関数）の推定結果が一致する | `SocEstimatorModelTest/matchesReferenceImplementation` |

## パラメータ同定（Issue #3）
| ID | 要求 | 検証方法 |
|---|---|---|
| REQ-ID-001 | ノイズのない試験データから R0・R1・C1・R2・C2 を誤差5%以内で推定する | `IdentifyParamsTest/recoversParamsFromCleanData` |
| REQ-ID-002 | 5 mVのセンサーノイズがあっても R0 を誤差5%以内で推定し、残差RMSEがノイズと同程度になる | `IdentifyParamsTest/robustToSensorNoise` |

## システム統合（Issue #5）
| ID | 要求 | 検証方法 |
|---|---|---|
| REQ-SYS-001 | プラント＋センサーノイズ＋推定器の統合環境で、300秒以降の推定誤差が2%以内 | `BmsSystemTest/convergesInClosedLoop` |
| REQ-SYS-002 | 300秒以降、真値が推定値±3σに収まる割合が95%以上（推定の不確かさが妥当） | `BmsSystemTest/trueSocWithinThreeSigma` |

## 非機能要件（Issue #6）
| ID | 要求 | 検証方法 |
|---|---|---|
| REQ-NFR-001 | テストは乱数シードを固定し、何度実行しても同じ結果になる | 各テストの `rng(0, "twister")` と後片付け（`addTeardown`） |
| REQ-NFR-002 | `bms` パッケージの行カバレッジを90%以上に保つ | `runTestsWithCoverage` の `reports/coverage/index.html` |
| REQ-NFR-003 | 入力の不正値（非有限値・長さ不一致・範囲外）を識別子付きのエラーで拒否する | 各テストの `verifyError`（エラーIDを検証） |
