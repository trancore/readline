# Readline

※ このアプリはバイブコーディングによって作成されています。

## Androidエミュレータで起動

Zedでコマンドパレット（`Cmd+Shift+P`）を開き、`task: spawn` を選択して
`Flutter: Android エミュレータで起動` を実行します。エミュレータが起動していない場合は
`Pixel_8` を自動起動し、起動完了後にFlutterアプリを実行します。

開発時はローカルのモックAPIを自動起動し、Androidエミュレータから
`http://10.0.2.2:8787` へ接続します。モックAPIだけを起動する場合は `pnpm mock`、
またはZedの `Mock API: 起動` タスクを実行します。

別のAVDを使う場合は、タスクの環境変数 `ANDROID_AVD_NAME` にAVD名を指定してください。

Readlineは、iOS・Android・macOSで利用する個人向けRSS/Atomリーダーです。FlutterクライアントとCloudflare Workers/D1バックエンドを1つのリポジトリで管理します。

## 主な機能

- RSS/Atomフィードの登録、取得、重複排除
- 未読・既読・スター状態の端末間同期
- Driftによる記事・Feed・Categoryのローカルキャッシュとオフライン表示
- フィード、カテゴリー、記事の管理API
- 15分ごとの定期フィード取得
- 既読・非スター記事の保持期間cleanup（設定から30〜365日に変更可能）
- OPMLのインポート・エクスポート
- 通知ルールと通知端末の登録
- Firebase Messagingによる通知許可・FCM Token登録と更新
- FCM HTTP v1によるAndroid通知とFirebase経由のAPNs通知送信
- モバイル向けスタックナビゲーションとmacOS向け3ペイン表示

> [!NOTE]
> 本番Cloudflare環境へのデプロイは未完了です。

## リポジトリ構成

```text
readline/
├── apps/
│   └── flutter_app/       # iOS / Android / macOS クライアント
├── services/
│   ├── worker/            # Cloudflare Worker API・Cron・D1 migration
│   └── mock-server/       # Flutter開発用のインメモリAPI
├── docs/                  # Docsifyプロジェクト設計書
├── package.json           # pnpm workspace scripts
├── pnpm-workspace.yaml    # workspace定義
└── README.md
```

## 必要な環境

- Node.js 22以降
- pnpm 10以降
- Flutter SDK（Dart 3.12以降）
- CloudflareアカウントとWrangler CLI

## ローカル開発

### バックエンド

```sh
pnpm install
cp services/worker/.dev.vars.example services/worker/.dev.vars
cd services/worker
pnpm exec wrangler d1 migrations apply readline --local
pnpm dev
```

開発用トークンは`services/worker/.dev.vars`の`APP_API_TOKEN`に設定します。

### Flutterアプリ

別のターミナルで実行します。

```sh
cd apps/flutter_app
flutter pub get
flutter run \
  --dart-define=API_BASE_URL=http://localhost:8787 \
  --dart-define=API_TOKEN=development-token
```

Android Emulatorからホストへ接続する場合、`API_BASE_URL`のホストには通常`10.0.2.2`を指定します。

## 検証

```sh
pnpm typecheck
pnpm test
cd apps/flutter_app
flutter analyze
flutter test
```

WorkerのHTTP共通処理は`services/worker/src/http.ts`、Flutterの設定永続化と記事詳細UIはそれぞれ`app_preferences.dart`、`entry_detail.dart`に分離しています。機能追加時は対応する単体テストも同じ責務のテストファイルへ追加してください。

## Cloudflareへのデプロイ

1. D1データベースを作成します。
2. `services/worker/wrangler.toml`の`database_id`を実際のIDへ変更します。
3. リモートD1へmigrationを適用します。
4. `APP_API_TOKEN`をWorker Secretへ登録します。
5. Workerをデプロイします。

```sh
cd services/worker
pnpm exec wrangler d1 create readline
pnpm exec wrangler d1 migrations apply readline --remote
pnpm exec wrangler secret put APP_API_TOKEN
pnpm exec wrangler secret put FIREBASE_PROJECT_ID
pnpm exec wrangler secret put FIREBASE_CLIENT_EMAIL
pnpm exec wrangler secret put FIREBASE_PRIVATE_KEY
pnpm deploy
```

## プロジェクト設計書

Docsify形式の設計書は[`docs/`](docs/)にあります。ローカルでは次のコマンドで確認できます。

```sh
pnpm docs
```

詳細は[設計書トップ](docs/README.md)を参照してください。

## ライセンス

現時点ではライセンスを設定していません。外部公開・再配布する場合は、利用条件を定めた`LICENSE`を追加してください。
