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
| REQ-EKF-004 | Simulinkに組み込めるよう、コード生成に対応した実装とする | Issue #5 で検証 |
