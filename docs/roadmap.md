# 実装状況とロードマップ

## 現在の実装状況

| 機能 | 状態 | 備考 |
| --- | --- | --- |
| Flutter shell | 完了 | iOS・Android・macOS生成済み |
| レスポンシブ記事UI | 完了 | Mobile stack / Desktop 3-pane |
| Feed・Category API | 完了 | CRUD、即時Feed取得 |
| 記事一覧・状態同期 | 完了 | cursor、既読、スター、一括既読 |
| RSS/Atom parser | 完了 | 基本形式と重複排除 |
| Scheduled fetch | 完了 | 15分間隔、最大20 Feed |
| OPML | 完了 | import/export |
| 集約通知 | 完了 | 一定間隔・毎日指定時刻、未読がある場合のみ1件送信 |
| Push Token保存 | 完了 | Device upsert/delete |
| FCM/APNs送信 | 完了 | FCM HTTP v1 OAuth送信、APNs中継、失効Token無効化 |
| Flutter Push登録 | 完了 | 許可取得、FCM Token登録・更新・解除を実装。Firebaseプロジェクト設定は環境ごとに必要 |
| ローカルDB cache | 完了 | DriftでCategory・Feed・Entryを保存、オフライン表示対応 |
| 記事cleanup job | 完了 | Cronで既読・非スターの保持期間超過記事を削除、アプリから30〜365日に変更可能 |
| 本番デプロイ | 未完了 | D1 ID・Secret・実環境検証が必要 |
| CI/CD | 未完了 | 自動test/deploy未設定 |

## 推奨する次の実装順序

1. Cloudflare D1を作成し、staging相当のWorkerへデプロイする。
2. 実在Feedを使った取得・pagination・状態同期のintegration testを追加する。
3. 差分同期APIを実装し、通信量と同期範囲を最適化する。
4. GitHub Actions等でtypecheck、test、deployを自動化する。

## 完了条件

本番MVPは、3プラットフォームの実機でFeed追加、定期取得、一覧表示、既読・スター同期、OPML import、通知受信を確認し、cleanupと監視を含めて継続運用できる状態を完了とします。
