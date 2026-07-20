# システムアーキテクチャ

## コンテキスト

```mermaid
C4Context
  title Readline システムコンテキスト
  Person(user, "利用者", "1人の個人ユーザー")
  System(readline, "Readline", "購読、閲覧、既読・スター同期")
  System_Ext(feed, "RSS/Atom配信元", "記事メタデータを配信")
  System_Ext(push, "FCM / APNs", "プッシュ通知を配信")
  Rel(user, readline, "閲覧・操作")
  Rel(readline, feed, "定期取得", "HTTPS")
  Rel(readline, push, "FCM HTTP v1で通知送信")
```

## コンテナ構成

```mermaid
flowchart TB
  subgraph Client[Flutterクライアント]
    UI[レスポンシブUI]
    APIClient[APIクライアント]
    Cache[(Drift / SQLite cache)]
    UI --> APIClient
    UI --> Cache
  end
  subgraph Cloudflare[Cloudflare]
    Router[Hono Router]
    Auth[Bearer認証]
    Fetcher[Feed Fetcher]
    Parser[RSS/Atom Parser]
    DB[(D1)]
    Router --> Auth
    Router --> DB
    Router --> Fetcher
    Fetcher --> Parser
    Fetcher --> DB
  end
  APIClient -->|JSON API| Router
  APIClient -->|取得成功時に更新| Cache
  Cron[Cron Trigger] --> Fetcher
  Fetcher -->|HTTPS| External[外部フィード]
```

## リポジトリ境界

```text
apps/flutter_app/
  lib/main.dart             アプリ構成、Reader画面、API・キャッシュ連携
  lib/app_preferences.dart  Theme・通知設定の型と永続化
  lib/entry_detail.dart     記事詳細、共有、アプリ内WebView起動
  lib/api.dart              JSON APIクライアントと共通エラー
  lib/local_database.dart   Driftローカルキャッシュ
  lib/push_registration.dart Firebase Messaging・Device登録
  ios/ android/ macos/      プラットフォームプロジェクト

services/worker/
  src/index.ts              認証、routing、CRUD API、scheduled handler
  src/http.ts               JSON envelope、入力補助、ID・Bearer検証
  src/fetcher.ts            Feed取得、新規記事保存
  src/messaging.ts          集約通知の時刻判定・FCM送信・無効Token処理
  src/settings.ts           アプリ設定の取得・更新
  src/rss.ts                RSS/Atomの正規化
  src/types.ts              Worker bindingsと内部型
  migrations/               D1 schema migration
  test/                     Workerテスト

docs/                       Docsify設計書
```

## クライアント設計

画面幅が900px未満の場合はDrawerとスタックナビゲーション、900px以上ではサイドバー・記事一覧・記事詳細の3ペインを表示します。API URLとトークンは`--dart-define`から注入します。

Category・Feed・EntryはDrift/SQLiteへ保存します。起動時はキャッシュを先に表示してからAPIで再検証し、取得成功時に画面とキャッシュを更新します。通信失敗時はキャッシュ表示を維持します。既読・スター操作もキャッシュへ反映し、API失敗時は元の状態へ戻します。

通知設定が有効な場合はFirebase Messagingの通知許可を取得し、FCM Tokenを`POST /devices`へ登録します。Token更新時は新しいDeviceへ切り替え、設定を無効にした場合はWorkerのDevice登録とFirebase Tokenを解除します。Firebase設定がないローカル環境では登録処理だけを安全にスキップします。

## Worker設計

`src/index.ts`がHTTPとscheduled handlerのエントリーポイントです。全HTTP routeにBearer認証を適用し、入力はZodで検証します。ID、body、認証、成功・失敗のJSON envelopeは`src/http.ts`へ集約しています。

Feed取得は`src/fetcher.ts`に分離し、XML正規化は`src/rss.ts`が担当します。この分離により、RSS/Atomの差異をAPI routeから隠蔽します。

## 主要シーケンス

### フィード追加

```mermaid
sequenceDiagram
  participant App as Flutter App
  participant API as Worker API
  participant Feed as RSS/Atom配信元
  participant DB as D1
  App->>API: POST /feeds
  API->>DB: feedsへ仮登録
  API->>Feed: XML取得（12秒timeout）
  Feed-->>API: RSS/Atom
  API->>API: parse・normalize
  loop 新規記事
    API->>DB: INSERT OR IGNORE entries
    API->>DB: entry_states作成
  end
  API-->>App: 登録済みFeed
```

### 記事状態の同期

```mermaid
sequenceDiagram
  participant A as 端末A
  participant API as Worker
  participant DB as D1
  participant B as 端末B
  A->>API: PATCH /entries/:id/state
  API->>DB: read/starred・時刻を更新
  API-->>A: 更新状態
  B->>API: GET /entries?view=unread
  API->>DB: 現在状態を検索
  API-->>B: 同期済み記事一覧
```
