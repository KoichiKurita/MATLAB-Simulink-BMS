# 脅威分析の結果

`data/tara.csv` から `generateTaraReport` で生成しています。直接編集しないでください。
評価の方法と前提は [tara.md](tara.md) を参照してください。

| ID | リスク値 | 資産 | 脅威 | 被害 | 影響 | 攻撃の容易さ | 対応 | 目標 | 対策 | 状況 | 検証 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| TS-01 | 4 | 電流・温度のCANメッセージ | 偽の測定値を注入する（なりすまし・改ざん） | SOCの誤推定や過電流・高温の見逃しにより発火に至る | Severe | Medium | 低減 | CG-01 | メッセージ認証コード（MAC）の検証 | 実装済み | SecureCanTest/rejectsTamperedFrame |
| TS-02 | 4 | 電流・温度のCANメッセージ | 正規のメッセージを記録して再送する（リプレイ） | 古い正常値を信じて異常を見逃す | Severe | Medium | 低減 | CG-02 | フレッシュネスカウンターの検証 | 実装済み | SecureCanTest/rejectsReplayedFrame |
| TS-03 | 4 | CAN通信 | 大量送信で通信を妨害する（DoS） | 測定値が届かず保護が遅れる | Major | High | 低減 | CG-03 | 受信途絶の検知とフェイルセーフへの移行 | 実装済み | SafetySystemTest/tripsOnCommunicationLoss |
| TS-04 | 3 | 異常のリセット要求 | リセット要求になりすます | 異常が残ったままコンタクタが閉じる | Major | Medium | 低減 | CG-04 | 正常に戻っているときだけ復帰する | 実装済み | ProtectionModelTest/resetRecoversOnlyWhenSafe |
| TS-06 | 3 | 保護しきい値などのパラメータ | 診断通信から書き換える | 過電圧や高温の保護が無効になる | Severe | Low | 共有 | CG-05 | 診断アクセスの認証（ECU基盤の要件とする） | 範囲外 | — |
| TS-07 | 3 | BMSソフトウェア | 不正なソフトウェアに書き換える | 保護機能全体が無効になる | Severe | Low | 共有 | CG-05 | セキュアブートと署名検証（ECU基盤の要件とする） | 範囲外 | — |
| TS-05 | 2 | セルバランスの許可信号 | 許可信号になりすます | 不適切な放電による過熱や過放電 | Moderate | Medium | 低減 | CG-04 | 電流・電圧・温度の条件を満たすときだけ放電する | 実装済み | BalancingFunctionsTest/blockedWhenNotAllowed |
| TS-08 | 2 | センサー配線 | 配線を細工して固定値を入力する | セル電圧の異常を見逃す | Severe | Very low | 低減 | CG-03 | センサー固着・断線の検知 | 実装済み | SafetySystemTest/detectsSensorFault |
| TS-09 | 1 | SOCなどの状態情報 | CANを傍受して使用状況を知る | 利用者の行動の一部が推測される | Negligible | High | 受容 | — | — | 受容 | — |
