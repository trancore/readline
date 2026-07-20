# フィード取得と同期

## 定期取得

Cron Triggerは15分間隔でWorkerのscheduled handlerを起動します。Workerは次の条件で取得期限が到来したFeedを最大20件選択します。

```text
enabled = 1
AND (
  last_fetched_at IS NULL
  OR last_fetched_at + fetch_interval_minutes <= 現在時刻
)
```

同じscheduled handlerで記事cleanupも実行し、既読・非スターかつ設定された保持日数を超えた記事を削除します。保持日数はSettings APIで30〜365日に変更でき、初期値は90日です。Feed取得とcleanupは独立して並行実行されます。

## 処理フロー

```mermaid
flowchart TD
  Start[Cron / 手動取得] --> Due[期限到来Feedを最大20件取得]
  Due --> Request[XMLをHTTPS取得]
  Request -->|12秒超過/HTTP error| Error[last_error保存]
  Request --> Parse[RSS/Atom parse]
  Parse --> Normalize[Entryへ正規化]
  Normalize --> Insert[INSERT OR IGNORE]
  Insert --> New{新規記事?}
  New -->|Yes| State[entry_states作成]
  State --> Pending[次回の集約通知候補]
  New -->|No| Next[次の記事]
  Rules --> Next
  Next --> Update[last_fetched_at更新]
```

## Parserの対応

- RSS 2.xの`channel/item`
- RDF形式のitem
- Atomの`feed/entry`
- GUID/ID、link、title、summary/content、author、published/updated
- image enclosureまたはmedia content URL

フル記事本文はクロールせず、配信Feedに含まれるsummary/contentのみ保存します。

## 状態同期

D1が既読・スター状態の正です。Flutterは操作時にoptimistic updateを行い、APIが失敗した場合は元の状態へ戻します。他端末は次回の一覧取得時にD1の最新状態を受け取ります。

FlutterはDriftのローカルDBを持ち、起動時と通信失敗時にキャッシュを表示します。現在は差分同期用の`updated_since` APIを持たないため、記事一覧の再取得がサーバーとの同期単位です。

## 通知評価

Feedごとの即時通知は行いません。scheduled handlerがFeed取得を終えた後、前回の通知確認以降に追加された未読記事があるかを確認し、設定したタイミングで端末ごとに1件の集約通知を送ります。

通知タイミングは次のいずれかです。

- 一定間隔（1・3・6・12・24時間）
- 毎日、指定したローカル時刻

通知タイトルは`Readline`、本文は`新しい未読記事があります`で、個別のFeed名や記事名は含めません。AndroidはFCM、iOS・macOSはFirebaseに登録したAPNs認証キーを通じてAPNsへ中継されます。

- 1回の集約通知につき有効なDeviceを最大20件処理
- 通知送信の失敗はFeed取得結果から分離
- `UNREGISTERED`またはToken固有の`INVALID_ARGUMENT`を返したDeviceは無効化
- payloadには未読一覧を開くための`view=unread`を含める
