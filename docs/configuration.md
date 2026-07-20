# 設定リファレンス

Readlineの設定は、端末内の表示設定、D1に保存するアプリ設定、Flutterビルド時設定、Worker設定、秘密情報の5層に分かれます。

## 設定の所在

```mermaid
flowchart TD
  UI[設定画面] --> SP[SharedPreferences]
  UI --> API[PATCH /settings]
  API --> D1[(app_settings)]
  DEF[--dart-define] --> APP[Flutter App]
  TOML[wrangler.toml] --> W[Worker Runtime]
  SEC[Wrangler Secrets] --> W
```

| 種別 | 保存・定義場所 | 反映タイミング |
| --- | --- | --- |
| テーマ、色、通知ON/OFF | 端末 SharedPreferences | 即時 |
| 保持期間、通知スケジュール | D1 `app_settings` | 保存後、次回処理から |
| API URL、Bearer Token | `--dart-define` | Flutterビルド / 起動時 |
| Cron、D1 binding、互換日 | `wrangler.toml` | Workerデプロイ時 |
| API / Firebase秘密情報 | Wrangler Secrets | Workerデプロイ環境 |

## アプリの設定画面

### 表示設定

| 項目 | 選択肢 | 既定値 | 保存先 |
| --- | --- | --- | --- |
| Theme | System / Light / Dark | System | SharedPreferences |
| Color | Forest / Ocean / Violet / Sunset | Forest | SharedPreferences |

アクセント色はそれぞれ `#176B55`、`#1565C0`、`#6A4C93`、`#C2410C` をMaterial 3のseed colorとして使います。

### 通知設定

| 項目 | 値 | 既定値 |
| --- | --- | --- |
| Notifications | 有効 / 無効 | 無効 |
| Schedule | `interval` / `daily` | `interval` |
| Interval | 1 / 3 / 6 / 12 / 24時間 | 6時間 |
| Daily time | 00:00〜23:59 | 09:00 |
| Timezone offset | UTCとの差（分） | 保存時の端末オフセット |

通知ON/OFFは端末に保存し、スケジュールはD1へ保存します。通知を有効にしても、Firebaseの設定やWorker側のFirebase秘密情報がない環境ではPush配信されません。

### 記事保持期間

| 項目 | 制約 | 既定値 | 削除対象 |
| --- | --- | --- | --- |
| Entry retention | 30〜365日 | 90日 | 期限超過かつスターなしの記事 |

## Flutterビルド時設定

`apps/flutter_app/lib/api.dart` は次のcompile-time environmentを参照します。

| キー | 用途 | 開発時の既定値 |
| --- | --- | --- |
| `API_BASE_URL` | Worker APIのorigin | `http://localhost:8787` |
| `API_TOKEN` | `Authorization: Bearer` のToken | `development-token` |

```bash
flutter run \
  --dart-define=API_BASE_URL=https://readline-api.example.workers.dev \
  --dart-define=API_TOKEN=replace-with-a-secure-token
```

Android Emulatorからホスト上のmock serverへ接続する場合は、通常 `http://10.0.2.2:8787` を指定します。実機では開発PCのLAN上のアドレスを使います。

> [!WARNING]
> `--dart-define` の値はアプリバイナリから完全には秘匿できません。現行の共通Token方式は個人利用を前提としています。

## 端末内Preferences

| Key | 型 | 内容 |
| --- | --- | --- |
| `theme_mode` | String | `system` / `light` / `dark` |
| `color_theme` | String | `forest` / `ocean` / `violet` / `sunset` |
| `notifications_enabled` | bool | 通知の有効状態 |
| `push_device_id` | int | Workerに登録されたDevice ID |

値が存在しない、または不正な場合は安全な既定値へフォールバックします。

## Workerランタイム設定

`services/worker/wrangler.toml` の主要設定です。

| 設定 | 現在値 | 意味 |
| --- | --- | --- |
| `name` | `readline-api` | Worker名 |
| `main` | `src/index.ts` | エントリーポイント |
| `compatibility_date` | `2026-07-19` | Workers Runtime互換日 |
| `compatibility_flags` | `nodejs_compat` | Node.js互換APIを有効化 |
| `workers_dev` | `true` | `workers.dev` への公開を許可 |
| `observability.enabled` | `true` | Observabilityを有効化 |
| `triggers.crons` | `*/15 * * * *` | 15分ごとにscheduled handlerを実行 |
| D1 binding | `DB` | WorkerコードからD1へアクセスする名前 |
| D1 database | `readline` | 利用するD1データベース |
| migrations | `migrations` | SQL migration格納先 |

### Feed単位の設定

`feeds.fetch_interval_minutes` の既定値は60分です。Cron自体は15分ごとですが、各Feedは `last_fetched_at + fetch_interval_minutes` を過ぎた場合だけ取得されます。`enabled = 0` のFeedは自動取得対象外です。

## Worker Secrets

| Secret | 必須 | 用途 |
| --- | --- | --- |
| `APP_API_TOKEN` | 必須 | 全HTTP APIのBearer認証 |
| `FIREBASE_PROJECT_ID` | Push利用時 | FCM HTTP v1のProject ID |
| `FIREBASE_CLIENT_EMAIL` | Push利用時 | Service AccountのClient Email |
| `FIREBASE_PRIVATE_KEY` | Push利用時 | OAuth署名用秘密鍵 |

```bash
cd services/worker
pnpm wrangler secret put APP_API_TOKEN
pnpm wrangler secret put FIREBASE_PROJECT_ID
pnpm wrangler secret put FIREBASE_CLIENT_EMAIL
pnpm wrangler secret put FIREBASE_PRIVATE_KEY
```

秘密値は `wrangler.toml` やGit管理対象ファイルへ直接書かず、Wrangler Secretsまたはローカル専用の秘密情報ストアで管理します。

## D1アプリ設定

`app_settings` はID `1` の単一行を共有設定として利用します。

| カラム | 型 | 既定値 / 範囲 | 説明 |
| --- | --- | --- | --- |
| `entry_retention_days` | INTEGER | 90 / 30〜365 | 記事保持日数 |
| `notification_mode` | TEXT | `interval` | `interval` または `daily` |
| `notification_interval_hours` | INTEGER | 6 / 1〜168 | 通知間隔 |
| `notification_time_minutes` | INTEGER | 540 / 0〜1439 | 0時からの分数 |
| `notification_timezone_offset_minutes` | INTEGER | 0 / -840〜840 | UTCとの差（分） |
| `last_notification_at` | TEXT? | null | 最終通知日時 |
| `updated_at` | TEXT | CURRENT_TIMESTAMP | 最終更新日時 |

APIからは `GET /settings` で取得し、`PATCH /settings` で部分更新します。入力範囲はZodで検証されます。

## Firebaseクライアント設定

Flutter側ではFirebase CoreとFirebase Messagingを使います。プラットフォーム別のFirebase設定ファイルと生成済み `firebase_options.dart` が必要です。

- Android: `android/app/google-services.json`
- iOS / macOS: `GoogleService-Info.plist`
- Dart: `lib/firebase_options.dart`

通知権限が拒否された場合、Device登録は行いません。Firebase未設定のローカル環境では初期化エラーを捕捉し、アプリの閲覧機能は継続します。

## 主要な依存関係

| レイヤー | パッケージ | 役割 |
| --- | --- | --- |
| Flutter | `http` | Worker API通信 |
| Flutter | `drift`, `drift_flutter` | SQLiteキャッシュ |
| Flutter | `shared_preferences` | 端末設定 |
| Flutter | `firebase_core`, `firebase_messaging` | Push通知 |
| Flutter | `url_launcher`, `share_plus` | アプリ内WebViewでの元記事表示と共有 |
| Worker | `hono` | HTTP routing |
| Worker | `zod` | 入力検証 |
| Worker | `fast-xml-parser` | RSS / Atom解析 |

## 設定変更時の確認リスト

- API URLとTokenがFlutter側・Worker側で一致している
- D1 migrationを適用してから新しいWorkerをデプロイする
- Cron変更時にFeed取得頻度と通知時刻の精度を確認する
- FirebaseのProject ID、Service Account、クライアント設定が同じProjectを指す
- 本番Tokenや秘密鍵がGit管理対象に含まれていない
- 保持期間を短くする場合、次回Cronで削除される記事範囲を確認する
