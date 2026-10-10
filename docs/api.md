# API設計

## 共通仕様

Base URLは環境ごとのWorker URLです。全endpointで次のHeaderを要求します。

```http
Authorization: Bearer <APP_API_TOKEN>
Content-Type: application/json
```

成功レスポンス：

```json
{ "data": {}, "error": null }
```

エラーレスポンス：

```json
{
  "data": null,
  "error": { "code": "BAD_REQUEST", "message": "エラー内容" }
}
```

## Endpoint一覧

### Settings

| Method | Path | 用途 |
| --- | --- | --- |
| GET | `/settings` | アプリ共通設定を取得 |
| PATCH | `/settings` | 記事保持日数・通知タイミングを更新 |

`PATCH /settings`は変更する項目だけを受け取ります。通知は一定間隔の`interval`または毎日指定時刻の`daily`を選択できます。時刻は0時からの分数、タイムゾーンはUTCからの差分（分）です。

```json
{
  "notification_mode": "daily",
  "notification_time_minutes": 540,
  "notification_timezone_offset_minutes": 540
}
```

### ヘルスチェック

| Method | Path | 説明 |
| --- | --- | --- |
| GET | `/health` | Workerの稼働確認。認証必須 |

### Category

| Method | Path | 説明 |
| --- | --- | --- |
| GET | `/categories` | Feed数を含む一覧 |
| POST | `/categories` | Category作成 |
| PATCH | `/categories/:id` | 名前・表示順更新 |
| DELETE | `/categories/:id` | Category削除 |

### Feed

| Method | Path | 説明 |
| --- | --- | --- |
| GET | `/feeds` | 未読数を含む購読一覧 |
| POST | `/feeds` | 登録後、直ちに取得・解析 |
| PATCH | `/feeds/:id` | URL、Category、間隔、有効状態等を更新 |
| DELETE | `/feeds/:id` | Feedと記事を削除 |
| POST | `/feeds/:id/fetch` | 指定Feedを即時取得 |

### Entry

| Method | Path | 説明 |
| --- | --- | --- |
| GET | `/entries` | 記事一覧と次cursor |
| GET | `/entries/:id` | 記事詳細 |
| PATCH | `/entries/:id/state` | 既読・スター更新 |
| POST | `/entries/mark-read` | 最大200件を一括更新 |
| POST | `/entries/mark-all-read` | 条件に一致する記事を全既読化 |

`GET /entries`のquery：

| Parameter | 値 | 既定値 |
| --- | --- | --- |
| `view` | `all`, `today`, `unread`, `starred` | `all` |
| `start_at` | ISO 8601日時（UTC offset付き） | なし |
| `end_at` | ISO 8601日時（UTC offset付き）。`start_at`とセットで指定し、終了時刻は範囲に含まない | なし |
| `feed_id` | 正の整数 | なし |
| `category_id` | 正の整数 | なし |
| `limit` | 1〜200 | 50 |
| `cursor` | `日時|記事ID` | なし |

`view=today`では`start_at`と`end_at`が必須です。記事の`published_at`がない場合は`created_at`を使って日時範囲を判定します。

### OPML

| Method | Path | Content-Type | 説明 |
| --- | --- | --- | --- |
| POST | `/opml/import` | XML | 最大500件を登録。初回取得は行わない |
| GET | `/opml/export` | XML | 現在の購読をOPML 2.0で出力 |

### 通知ルール

| Method | Path | 説明 |
| --- | --- | --- |
| GET | `/notification-rules` | 一覧 |
| POST | `/notification-rules` | 作成 |
| PATCH | `/notification-rules/:id` | 更新 |
| DELETE | `/notification-rules/:id` | 削除 |

### Device

| Method | Path | 説明 |
| --- | --- | --- |
| POST | `/devices` | iOS・Android・macOSのToken登録/upsert |
| DELETE | `/devices/:id` | Device削除 |

Flutterは通知許可後とFCM Token更新時に`POST /devices`を呼び、返却されたDevice IDを端末へ保存します。通知設定OFF時は保存したIDを`DELETE /devices/:id`へ渡します。

## Pagination

`GET /entries`は日時と記事IDの複合cursorを使います。レスポンスの`next_cursor`を次のリクエストへ渡すことで、同じ公開日時の記事を欠落・重複させずに取得します。
