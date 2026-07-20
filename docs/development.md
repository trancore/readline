# 開発・運用ガイド

## セットアップ

```sh
pnpm install
cp services/worker/.dev.vars.example services/worker/.dev.vars
cd apps/flutter_app && flutter pub get
```

`services/worker/.dev.vars`：

```dotenv
APP_API_TOKEN=development-token
```

## D1 migration

ローカル：

```sh
cd services/worker
pnpm exec wrangler d1 migrations apply readline --local
```

本番：

```sh
cd services/worker
pnpm exec wrangler d1 migrations apply readline --remote
```

Schema変更は既存migrationを書き換えず、連番の新しいSQLファイルとして追加します。

## 起動

### Firebase Messaging設定

Push通知を利用する環境ではFirebase CLIとFlutterFire CLIを導入し、Firebaseプロジェクトを選択して設定ファイルを生成します。

```sh
cd apps/flutter_app
flutterfire configure
```

AndroidはGoogle Play対応端末またはエミュレータを使用します。iOSではXcodeのRunner targetでPush NotificationsとBackground Modesの`Remote notifications`を有効にし、Firebase ConsoleへAPNs認証キーを登録します。macOSではPush NotificationsとKeychain Sharing capabilityも有効にします。

Worker：

```sh
cd services/worker
pnpm dev
```

Flutter：

```sh
cd apps/flutter_app
flutter run \
  --dart-define=API_BASE_URL=http://localhost:8787 \
  --dart-define=API_TOKEN=development-token
```

## 品質チェック

```sh
pnpm typecheck
pnpm test
cd apps/flutter_app
flutter analyze
flutter test
```

ルートの`pnpm test`と`pnpm typecheck`はWorkerを対象にします。FlutterはSDKとネイティブ依存が別管理のため、`apps/flutter_app`で解析・テストを実行します。

RSS parserを変更する場合はRSSとAtomのfixtureを追加し、GUID fallback、日時、link、summaryの正規化を検証します。D1 APIを拡張する場合は、次の段階としてMiniflare環境のintegration test追加を推奨します。

FlutterのDriftテーブルを変更した場合は生成コードを更新します。

```sh
cd apps/flutter_app
dart run build_runner build
```

## Docsify

```sh
pnpm docs
```

ブラウザーで`http://localhost:3000`を開きます。設計変更を伴う実装では、該当する`docs/*.md`も同じ変更で更新してください。

## 障害確認

| 症状 | 確認箇所 |
| --- | --- |
| 401 | Flutterの`API_TOKEN`とWorker Secret |
| D1 error | binding名`DB`、database ID、migration適用状況 |
| Feedが増えない | `feeds.last_error`、URL、timeout、XML形式 |
| Cronで取得されない | `enabled`、`last_fetched_at`、interval、Cron設定 |
| Flutterからlocalhostへ接続不能 | Emulator/実機から見たホスト名、HTTP権限 |
