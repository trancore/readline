# Readline Documentation

> **自分の情報源を、静かに読み進めるためのパーソナル RSS リーダー。**  
> Flutter のクロスプラットフォームアプリと、Cloudflare 上の軽量な同期基盤で構成されています。

<div class="hero-badges">
  <span>Flutter</span><span>Cloudflare Workers</span><span>D1</span><span>FCM</span><span>Offline cache</span>
</div>

## Readline でできること

<div class="feature-grid">
  <a class="feature-card" href="#/features?id=フィードを集約する"><b>📡 フィードを集約</b><span>RSS / Atom URLを登録し、カテゴリ別に整理。定期取得にも対応します。</span></a>
  <a class="feature-card" href="#/features?id=記事を効率よく読む"><b>📖 記事を読む</b><span>未読・すべて・スターを切り替え、詳細確認から元記事へ移動できます。</span></a>
  <a class="feature-card" href="#/features?id=既読とスターを管理する"><b>✅ 読書状態を管理</b><span>既読・スターを即座に更新。一括既読やフィード絞り込みも利用できます。</span></a>
  <a class="feature-card" href="#/features?id=オフラインでも確認する"><b>✈️ オフライン表示</b><span>直近のカテゴリ・フィード・記事を端末に保存し、通信失敗時も閲覧できます。</span></a>
  <a class="feature-card" href="#/features?id=新着通知を受け取る"><b>🔔 新着を通知</b><span>一定間隔または毎日の時刻を指定し、FCM 経由で新着を受け取れます。</span></a>
  <a class="feature-card" href="#/configuration"><b>🎨 好みに合わせる</b><span>ライト・ダーク・端末連動と、4種類のアクセントカラーを選べます。</span></a>
</div>

## 全体像

```mermaid
flowchart LR
  U[利用者] --> A[Flutter App]
  A <-->|HTTPS + Bearer| W[Cloudflare Worker]
  A <--> L[(端末 SQLite)]
  W <--> D[(Cloudflare D1)]
  C[Cron / 15分] --> W
  W --> R[RSS / Atom]
  W --> F[Firebase Cloud Messaging]
  F --> A
```

| レイヤー | 役割 | 主な技術 |
| --- | --- | --- |
| クライアント | 閲覧、状態操作、設定、オフラインキャッシュ | Flutter / Material 3 / Drift |
| API | 認証、入力検証、フィード・記事・設定の操作 | Cloudflare Workers / Hono / Zod |
| データ | 購読情報、記事、既読、通知設定を永続化 | Cloudflare D1 / SQLite |
| バックグラウンド | フィード巡回、古い記事の削除、集約通知 | Cron Triggers / FCM HTTP v1 |

## まず読むページ

1. [機能ガイド](features.md) — 画面と操作を利用者目線で確認する
2. [設定リファレンス](configuration.md) — アプリ、API、通知、デプロイ設定を確認する
3. [システムアーキテクチャ](architecture.md) — コンポーネント間の処理経路を理解する
4. [開発・運用ガイド](development.md) — ローカル起動、テスト、デプロイを行う

> [!NOTE]
> このドキュメントはリポジトリ内の実装を正として記載しています。将来案は [実装状況とロードマップ](roadmap.md) に分離しています。

## ドキュメントマップ

| 知りたいこと | ページ |
| --- | --- |
| どんな操作ができるか | [機能ガイド](features.md) |
| どの設定があり、既定値は何か | [設定リファレンス](configuration.md) |
| なぜこの構成か、どう通信するか | [システムアーキテクチャ](architecture.md) |
| API の Path、入力、応答 | [API設計](api.md) |
| D1 と端末キャッシュの構造 | [データ設計](data-model.md) |
| フィード巡回と通知のタイミング | [フィード取得と同期](feed-and-sync.md) |
| Cloudflare / Firebase の構成 | [インフラストラクチャ](infrastructure.md) |
| セットアップ、テスト、デプロイ | [開発・運用ガイド](development.md) |
| 認証や秘密情報の扱い | [セキュリティ](security.md) |

