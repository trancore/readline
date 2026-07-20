# セキュリティ

## 認証モデル

Readlineは単一ユーザーMVPのため、共有Bearer Tokenを採用しています。Worker Secretの`APP_API_TOKEN`と一致するTokenだけを受け付けます。比較時は双方をSHA-256で固定長化し、全バイトを走査して短絡比較を避けます。`/health`を含む全endpointが認証対象です。

## Secret管理

- 本番TokenをGitへcommitしない。
- ローカル値は`.dev.vars`へ置き、サンプルには実Tokenを記載しない。
- 本番値は`wrangler secret put APP_API_TOKEN`で設定する。
- Firebase Service AccountのProject ID、client email、private keyはWorker Secretへ分割して保存する。
- Service Account JSONやprivate keyをリポジトリ、ログ、Flutterアプリへ含めない。
- Flutterへの`--dart-define`値はアプリバイナリから完全には秘匿できない点を認識する。

## 現在のリスク

共有Tokenはクライアントバイナリから抽出される可能性があります。また、有効期限、端末失効、Token rotationの仕組みがありません。個人利用・限定配布を前提とする暫定方式です。

## 将来の改善

1. Cloudflare Access、OAuth/OIDC、または端末登録型認証へ移行する。
2. Tokenごとの識別、失効、rotationを実装する。
3. API rate limitと監査ログを追加する。
4. Feed URLのSSRF対策としてprivate address、redirect、response sizeを制限する。
5. 外部Feed XMLの最大サイズを制限する。
6. Firebase Service Account鍵を定期的にrotationし、不要な鍵を失効する。

## データ最小化

記事本文・画像バイナリは保存せず、Feedに含まれるメタデータと外部URLだけを保存します。Push Tokenは通知実装に必要な値であり、ログへ出力しない運用が必要です。
