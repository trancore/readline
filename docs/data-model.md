# データ設計

## ER図

```mermaid
erDiagram
  CATEGORIES ||--o{ FEEDS : groups
  FEEDS ||--o{ ENTRIES : contains
  ENTRIES ||--|| ENTRY_STATES : has
  FEEDS o|--o{ NOTIFICATION_RULES : targets
  CATEGORIES o|--o{ NOTIFICATION_RULES : targets

  CATEGORIES {
    integer id PK
    text name
    integer sort_order
    text created_at
    text updated_at
  }
  FEEDS {
    integer id PK
    text title
    text feed_url UK
    text site_url
    text icon_url
    integer category_id FK
    text last_fetched_at
    text last_error
    integer fetch_interval_minutes
    integer enabled
  }
  ENTRIES {
    integer id PK
    integer feed_id FK
    text guid
    text title
    text url
    text summary
    text author
    text image_url
    text published_at
    text created_at
  }
  ENTRY_STATES {
    integer entry_id PK, FK
    integer read
    integer starred
    text read_at
    text starred_at
    text updated_at
  }
  NOTIFICATION_RULES {
    integer id PK
    text name
    text keyword
    integer feed_id FK
    integer category_id FK
    integer enabled
  }
  DEVICES {
    integer id PK
    text platform
    text push_token UK
    integer enabled
    text created_at
    text updated_at
  }
  APP_SETTINGS {
    integer id PK
    integer entry_retention_days
    text updated_at
  }
```

## テーブル責務

| テーブル | 責務 | 主な制約 |
| --- | --- | --- |
| `categories` | Feedの分類と表示順 | `id` PK |
| `feeds` | 購読先と取得状態 | `feed_url` UNIQUE |
| `entries` | 記事メタデータ | `(feed_id, guid)` UNIQUE |
| `entry_states` | 単一ユーザーの記事状態 | `entry_id` PK/FK |
| `notification_rules` | Feed・Category・Keyword条件 | 対象FKは任意 |
| `devices` | Push Token | `push_token` UNIQUE |
| `app_settings` | 全端末共通の運用設定 | `id = 1`、保持日数30〜365日 |

## 削除規則

- Category削除時、Feedの`category_id`は`NULL`になる。
- Feed削除時、紐づくEntryとFeed対象の通知ルールは削除される。
- Entry削除時、`entry_states`も削除される。
- Category対象の通知ルールはCategoryとともに削除される。

## 重複排除

記事識別子は次の優先順位で決定します。

1. RSS GUIDまたはAtom ID
2. 記事URL
3. `title + published_at + url`のSHA-256

D1の`UNIQUE(feed_id, guid)`と`INSERT OR IGNORE`により、同一Feed内での再登録を防ぎます。

## 日時

日時はD1の`CURRENT_TIMESTAMP`またはISO 8601文字列としてTEXT列へ保存します。記事一覧は`published_at`がある場合はそれを、ない場合は`created_at`を使用し、同時刻の記事は`id`降順で安定ソートします。

## 保持期間

Cron Triggerの実行時に、`published_at`（未設定の場合は`created_at`）が設定された保持日数を超えた「既読かつ非スター」の記事を削除します。保持日数は初期値90日で、アプリのSettingsから30〜365日の範囲で変更できます。未読記事、スター記事、境界時刻と同じ記事は保持します。Entry削除時は外部キーの`ON DELETE CASCADE`により対応するEntry Stateも削除されます。

## Flutterローカルキャッシュ

FlutterはDrift/SQLiteに`cached_categories`、`cached_feeds`、`cached_entries`を保持します。D1を正とし、ローカルDBは起動時の即時表示と通信失敗時の参照に使用します。API取得成功時にCategory・Feedを置換し、取得したEntryをupsertします。
