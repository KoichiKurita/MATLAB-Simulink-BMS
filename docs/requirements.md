# 要求一覧

## セルモデル（Issue #2）
| ID | 要求 | 検証方法 |
|---|---|---|
| REQ-CELL-001 | 電流積算（クーロンカウント）でSOCを計算する | `CellModelTest/coulombCounting` |
| REQ-CELL-002 | 休止時の端子電圧はOCV-SOC特性に一致する | `CellModelTest/restKeepsOcv` |
| REQ-CELL-003 | 直列抵抗は温度に依存し、低温ほど大きい | `CellModelTest/lowTemperatureIncreasesDrop` |
| REQ-CELL-004 | Simulinkモデルと参照実装（m関数）の出力が一致する | `CellModelTest/simulinkMatchesReference` |
| REQ-CELL-005 | 固定ステップ 0.1 s の離散モデルとして動作する | `buildCellModel` のソルバー設定（レビュー） |
