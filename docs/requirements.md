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

## 非機能要件（Issue #6、#18）
目標値の一覧と考え方は [non-functional.md](non-functional.md) を参照。
| ID | 要求 | 検証方法 |
|---|---|---|
| REQ-NFR-001 | テストは乱数シードを固定し、何度実行しても同じ結果になる | 各テストの `rng(0, "twister")` と後片付け（`addTeardown`） |
| REQ-NFR-002 | `bms` パッケージの行カバレッジを90%以上に保つ | `runTestsWithCoverage` の `reports/coverage/index.html` |
| REQ-NFR-003 | 入力の不正値（非有限値・長さ不一致・範囲外）を識別子付きのエラーで拒否する | 各テストの `verifyError`（エラーIDを検証） |
| REQ-NFR-004 | 全モデルが、選定したJMAAB規約チェック39項目に指摘なしで合格する | `runModelAdvisorChecks`（結果は [model-advisor.md](model-advisor.md)） |
| REQ-NFR-005 | 制御1周期分の計算時間の中央値が、制御周期（100 ms）の20%以内（PC上のMATLAB） | `NonFunctionalTest/stepTimeWithinBudget` |
| REQ-NFR-006 | `bms` パッケージの全関数の循環的複雑度が10以下で、全ファイルに説明がある | `NonFunctionalTest/functionsStaySimple`、`everyFileHasHelp` |
| REQ-NFR-007 | 要求IDに重複がなく、要求一覧とテストが互いに対応している | `TraceabilityTest/idsAreUnique`、`listedTestsExist`、`idsInTestsAreDefined` |

## 保護制御（Issue #7）
| ID | 要求 | 検証方法 |
|---|---|---|
| REQ-PROT-001 | 過電圧・低電圧・過電流・高温・低温を検知し、異常コード（ビット和）で識別する | `ProtectionFunctionsTest/detectsEachFault`、`ProtectionModelTest/detectsAndLatchesFault` |
| REQ-PROT-002 | 異常が0.5秒継続したら確定してコンタクタを開く（警告経由でも0.8秒以内） | `ProtectionModelTest/detectsAndLatchesFault` |
| REQ-PROT-003 | 0.5秒未満の一時的な異常（ノイズ）では遮断しない | `ProtectionModelTest/shortSpikeDoesNotTrip` |
| REQ-PROT-004 | 異常確定後は条件が戻っても保持し、リセット入力があり、かつ正常なときだけ復帰する | `ProtectionModelTest/resetRecoversOnlyWhenSafe` |
| REQ-PROT-005 | 警告は、解消してから1秒継続したら解除する（チャタリング防止） | `ProtectionModelTest/warningClearsAfterRecovery` |


## セルバランス（Issue #8）
| ID | 要求 | 検証方法 |
|---|---|---|
| REQ-BAL-001 | 休止時に、3%のSOCばらつきを1500秒以内に1%以下にする | `BalancingFunctionsTest/balancesPack` |
| REQ-BAL-002 | 放電のオンオフを頻繁に繰り返さない | `BalancingFunctionsTest/doesNotChatter` |
| REQ-BAL-003 | 許可なし・大電流・低電圧・高温のときは放電しない | `BalancingFunctionsTest/blockedWhenNotAllowed` |
| REQ-BAL-004 | Simulinkモデルと参照実装（m関数）の結果が一致する | `BalancingModelTest/matchesReferenceImplementation` |


## シナリオ・異常系（Issue #9）
| ID | 要求 | 検証方法 |
|---|---|---|
| REQ-SCN-001 | 6種類の運転シナリオで、300秒以降の推定誤差が1%以内、±3σに95%以上が収まる | `ScenarioTest/estimatesAccurately` |
| REQ-SCN-002 | 実際の初期SOC（10〜98%）によらず、300秒以降の推定誤差が1%以内 | `EstimatorRobustnessTest/convergesFromAnySoc` |
| REQ-SCN-003 | 電圧ノイズ20 mV、電流のずれ0.1 Aのそれぞれで、推定誤差が1%以内 | `EstimatorRobustnessTest/toleratesHighVoltageNoise`、`toleratesCurrentOffset` |
| REQ-SCN-004 | 過放電・過充電で、しきい値を超えてから0.8秒以内に遮断する | `ProtectionScenarioTest/tripsOnCellVoltage` |
| REQ-SCN-005 | しきい値ちょうどでは異常とせず、超えたら異常とする | `ProtectionBoundaryTest/faultsOnlyBeyondLimit` |

## ダッシュボード（Issue #13）
| ID | 要求 | 検証方法 |
|---|---|---|
| REQ-DASH-001 | テスト結果とシミュレーション結果を、生成日時・コミット・リリースとともにJSONで出力する | `DashboardExportTest/writesDataAndMeta` |
| REQ-DASH-002 | mainの全チェックが成功したときだけ、最新の結果をGitHub Pagesに公開する | `ci.yml` の `deploy` ジョブ（`needs` と `if` の条件） |

## セキュリティ（Issue #15）
| ID | 要求 | 検証方法 |
|---|---|---|
| REQ-SEC-001 | リスク値3以上の脅威に目標と対策を定め、実装済みの対策にはテストを対応づける | `TaraTest/highRisksHaveGoalAndControl`、`TaraTest/implementedControlsHaveTests` |
| REQ-SEC-002 | 暗号処理の結果が、FIPS 197 と RFC 4493 の計算例と一致する | `AesCmacTest/aesMatchesFips197`、`AesCmacTest/cmacMatchesRfc4493` |
| REQ-SEC-003 | 改ざんされた、または別の鍵で作られた測定値のフレームを拒否する | `SecureCanTest/rejectsTamperedFrame`、`rejectsWrongKey` |
| REQ-SEC-004 | 過去に送られたフレームの再送を拒否する | `SecureCanTest/rejectsReplayedFrame`、`stopsWhenCounterIsExhausted` |
| REQ-SEC-005 | 連続255回までの受信抜けがあっても、次の正規のフレームから復帰する | `SecureCanTest/toleratesLostFrames` |

## 故障診断・フェイルセーフ（Issue #17）
| ID | 要求 | 検証方法 |
|---|---|---|
| REQ-DIAG-001 | 正しいCANフレームが5回（0.5秒）続けて届かなければ通信途絶と判定し、その間は最後の値を保持する | `DiagnosticFunctionsTest/detectsCommunicationLoss` |
| REQ-DIAG-002 | 有効範囲（1.0〜4.8 V）を外れたセル電圧を、断線・短絡と判定する | `DiagnosticFunctionsTest/detectsOpenCircuit` |
| REQ-DIAG-003 | 電流が1 A以上変わったのに電圧が動かない状態が0.5秒続いたら、固着と判定する | `DiagnosticFunctionsTest/detectsStuckSensor` |
| REQ-DIAG-004 | 正常な運転、20 mVのノイズ、4回までの受信抜けでは、故障と判定しない | `DiagnosticFunctionsTest/healthySensorsGiveNoFault`、`toleratesShortLoss`、`SafetySystemTest/shortLossDoesNotTrip` |
| REQ-DIAG-005 | 故障を診断できる状態になってから1.5秒以内にコンタクタを開き、リセットまで保持する | `SafetySystemTest/tripsOnCommunicationLoss`、`detectsSensorFault`、`recoversOnlyAfterReset` |
| REQ-DIAG-006 | Simulinkモデルと参照実装（m関数）の結果が一致する | `SafetySystemTest/diagnosticsMatchReference` |
