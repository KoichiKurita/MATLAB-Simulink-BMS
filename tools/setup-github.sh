#!/usr/bin/env bash
set -euo pipefail
REPO="KoichiKurita/MATLAB-Simulink-BMS"

# ラベル
while IFS='|' read -r name color desc; do
  gh label create "$name" --repo "$REPO" --color "$color" --description "$desc" --force
done <<'EOF'
type:feature|1d76db|新機能
type:bug|d73a4a|不具合
type:docs|0075ca|ドキュメント
type:test|5319e7|テスト
type:ci|fbca04|CI/CD
type:chore|cfd3d7|環境・雑務
area:matlab|e99695|mファイル・m関数
area:simulink|f9d0c4|Simulink/Stateflowモデル
area:web|bfdadc|ダッシュボード
security|b60205|セキュリティ
nfr|0e8a16|非機能要件
EOF

# マイルストーン
ms() { gh api "repos/$REPO/milestones" -f title="$1" -f description="$2" --silent; }
M0="Phase 0: 環境構築";               ms "$M0" "開発環境・リポジトリ・ブランチ戦略"
M1="Phase 1: プラント＋EKF（MIL）";   ms "$M1" "電池モデルとSOC推定をMILで動かす"
M2="Phase 2: 保護制御＋テスト";       ms "$M2" "Stateflow保護制御とテスト整備"
M3="Phase 3: CI＋ダッシュボード公開"; ms "$M3" "GitHub ActionsとGitHub Pages"
M4="Phase 4: セキュリティ・故障注入"; ms "$M4" "TARA・改ざん検知・故障注入"

# Issue
issue() { gh issue create --repo "$REPO" --title "$1" --label "$2" --milestone "$3" --body "$4"; }
issue "開発環境構築とリポジトリ初期設定" "type:chore" "$M0" "ツール導入・MATLABプロジェクト・ブランチ保護・Issue整備"
issue "電池セル等価回路モデル（2RC）の作成" "type:feature,area:simulink" "$M1" "OCV-SOC特性と温度依存を含むセルモデル"
issue "パラメータ同定関数 bms.identifyParams の実装" "type:feature,area:matlab" "$M1" "lsqnonlinでRC定数を同定。argumentsブロックで入力検証"
issue "EKFクラス bms.SocEstimator の実装" "type:feature,area:matlab" "$M1" "classdefでEKFを実装し、予測・更新をメソッド化"
issue "EKFのSimulink統合（MATLAB Functionブロック）" "type:feature,area:simulink" "$M1" "m関数をそのままモデルから呼び出す"
issue "matlab.unittest による単体テスト整備" "type:test,area:matlab" "$M1" "パラメータ化テスト・許容誤差比較・エラーID検証"
issue "Stateflowによる保護制御（過電圧・過電流・過温度）" "type:feature,area:simulink" "$M2" "正常／警告／遮断の状態遷移"
issue "セルバランス制御の実装" "type:feature,area:simulink" "$M2" "パッシブバランス"
issue "シナリオ・境界値・異常系テスト" "type:test" "$M2" "走行パターン別のシナリオとparsimによる一括実行"
issue "Model Advisorによるモデリング規約チェック" "type:test,area:simulink" "$M2" "MAAB/JMAAB準拠の確認と結果の記録"
issue "buildfile.m によるビルドタスク定義" "type:ci,area:matlab" "$M3" "check → test → simulate → export"
issue "GitHub ActionsでのCI構築（setup-matlab / run-build）" "type:ci" "$M3" "テスト結果とカバレッジの出力"
issue "シミュレーション結果のJSON出力" "type:feature,area:matlab" "$M3" "jsonencodeでダッシュボード用データを生成"
issue "GitHub Pagesダッシュボードの作成" "type:feature,area:web" "$M3" "SOC推定誤差・保護作動・テスト結果の可視化"
issue "簡易TARA（ISO/SAE 21434）の作成" "type:docs,security" "$M4" "資産・脅威・対策の整理"
issue "CANメッセージ改ざん検知（MAC）のシミュレーション" "type:feature,security" "$M4" "SecOC相当のMAC付与と検知"
issue "故障注入テスト（センサー固着・ノイズ・断線）" "type:test,nfr" "$M4" "フェイルセーフへの移行を検証"
issue "非機能要件の数値化とREADME整備" "type:docs,nfr" "$M4" "実時間性・再現性・性能・保守性の指標"
