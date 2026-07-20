# インフラストラクチャ

## 本番構成

```mermaid
flowchart TB
  subgraph Device[利用者端末]
    iOS[iOS App]
    Android[Android App]
    macOS[macOS App]
  end
  subgraph Edge[Cloudflare Edge]
    Worker[readline-api Worker]
    Secret[APP_API_TOKEN<br/>Worker Secret]
    Cron[Cron Trigger<br/>*/15 * * * *]
    D1[(D1: readline)]
    Secret --> Worker
    Cron --> Worker
    Worker --> D1
  end
  iOS -->|HTTPS| Worker
  Android -->|HTTPS| Worker
  macOS -->|HTTPS| Worker
  Worker -->|HTTPS GET| Internet[RSS/Atom配信元]
  Worker -->|HTTP v1 / OAuth 2.0| Push[FCM / APNs]
```

## Cloudflareリソース

| リソース | 設定 | 役割 |
| --- | --- | --- |
| Worker | `readline-api` | APIとscheduled handler |
| D1 binding | `DB` | アプリデータの永続化 |
| Worker Secret | `APP_API_TOKEN` | APIの共有Bearer Token |
| Worker Secret | `FIREBASE_PROJECT_ID` | FCM送信先Firebase Project |
| Worker Secret | `FIREBASE_CLIENT_EMAIL` | Service Accountのclient email |
| Worker Secret | `FIREBASE_PRIVATE_KEY` | OAuth JWT署名用PKCS#8秘密鍵 |
| Cron Trigger | `*/15 * * * *` | 15分間隔で期限到来Feedと保持期間超過記事を処理 |

## Feed取得の負荷制御

- scheduled handler 1回あたり最大20 Feedを処理する
- Feedごとの`fetch_interval_minutes`は15〜1440分
- 外部Feed取得は12秒でtimeoutする
- 各Feedは`Promise.allSettled`で独立して処理する
- 既読・非スターの保持期間超過記事をscheduled handlerで削除する（初期値90日、設定範囲30〜365日）
- 通知送信は設定した間隔または指定時刻に集約し、1回あたり最大20端末へ送信する
- 記事一覧は標準50件、最大200件に制限する

## 環境

| 環境 | Worker | D1 | Token |
| --- | --- | --- | --- |
| ローカル | `wrangler dev` | ローカルD1 | `.dev.vars` |
| 本番 | Cloudflare Workers | リモートD1 | Worker Secret |

現状の`wrangler.toml`は単一環境です。ステージングが必要になった場合はWranglerのenvironmentを追加し、D1 IDとSecretを環境ごとに分離します。

## デプロイフロー

```mermaid
flowchart LR
  Code[Source] --> Check[Typecheck / Test]
  Check --> Migration[D1 Migration apply]
  Migration --> Deploy[wrangler deploy]
  Deploy --> Verify[GET /health]
```

CI/CD設定はまだありません。初期運用は手動デプロイとし、安定後にGitHub Actions等へ移行します。

## Docsify公開

`docs/`は静的ファイルだけで構成されています。GitHub Pagesでは公開元を`main`ブランチの`/docs`に設定できます。Cloudflare Pagesなどを利用する場合も、build commandなし・出力directoryを`docs`として公開できます。
