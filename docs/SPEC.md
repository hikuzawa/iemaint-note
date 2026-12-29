# 家メンテノート（IeMaint Note）仕様書

## 1. プロダクト方針
- **コンセプト**：家の「次にやること」と「消耗品の型番」を1つにまとめる、北欧ホームケア手帳。
- **インフラ**：完全ローカル保存・サーバーDB不要・維持費0円・オフライン完結。
- **対象端末**：iOS（Flutter / Bundle ID: `com.hikuzawa.iemaintnote`）。
- **姉妹コンセプト**：車版 `garage-note` の期限リマインド＋消耗品管理＋型番メモ＋維持費集計を「住まい・家電・防災備蓄」向けに横展開。

## 2. デザインシステム（Stitch 確定版）
- **Stitch プロジェクト**：`IeMaint Note iOS UI` (`projects/7443575513955961759`)
- **デザインシステム ID**：`assets/3380749115761212399`
- **カラーパレット**：
  - Primary / 余裕あり / 主ボタン：`#3A6B5C`（淡背景 `#EDF4F1` / 境界 `#C9DDD5` / アクティブタブピル `#C8EDE0`）
  - Background（ウォームリネン）：`#F8F7F3`
  - Surface（カード）：`#FFFFFF`（1px境界線 `#E4E1D8` / 区切り線 `#EFECE5`）
  - Text Primary：`#262928` / Text Secondary：`#6D726E`
  - Status Overdue（期限超過）：`#D9534F`（淡背景 `#FCEEEE`）
  - Status Due Soon（もうすぐ・テラコッタ）：`#D97736`（淡背景 `#FDF3EA`）
- **角丸・表現**：カード `14px`、ボタン・入力 `12px`、バッジ・チップ・FAB ピル形状。ステータス色は必ずアイコン＋日本語ラベルを併用。

## 3. 画面構成（4タブ + 詳細プッシュ + 追加シート）
1. **ホーム (`home_screen.dart`)**：住まいのコンディションサマリー、緊急度別タスク（1タップ完了）、今月の住まい維持費ミニカード、`＋ 追加` FAB。
2. **場所別 (`rooms_screen.dart`)**：横スクロール部屋タブ、検索バー、残り日数プログレスバー付きカード。
3. **アイテム詳細 (`item_detail_screen.dart`)**：プッシュ遷移（下部タブなし）、保証終了バッジ、保証書/領収書写真（端末内保存）、型番メモ＆コピーボタン、Amazon/楽天検索ボタン、履歴タイムライン、スティッキー完了ボタン。
4. **メンテ項目を追加シート (`add_item_sheet.dart`)**：`定番プリセット`（15種・うち人気7種＋初期選択4種）/ `カスタムで追加`（編集モード共用）。
5. **コスト (`cost_calendar_screen.dart`)**：月間予定カレンダー（色ドット・日付選択アジェンダ）＋年間維持費カテゴリ別グラフ（積み上げ比率バー＋4区分内訳）＋単発コスト記録。
6. **設定 (`settings_screen.dart`)**：買い切りPro案内（`¥480`）、リマインド通知設定、表示・カスタマイズ（部屋編集・EC優先設定・週の始まり）、端末内保存ステータス、**CSV書き出し/復元のみ**（家族共有・JSONなし）。

## 4. データ保存キー（SharedPreferences）
- `iemaint_note_items_v1`：`MaintenanceItem` 配列
- `iemaint_note_logs_v1`：`MaintenanceLog` 配列
- `iemaint_note_settings_v1`：`AppSettings`
- `iemaint_note_pro_unlocked`：買い切り Pro 解放フラグ
- `iemaint_note_last_review_v1`：レビュー依頼の最終日時（90日クールダウン）
- 写真実体：`<ApplicationDocumentsDirectory>/iemaint_photos/`

## 5. CSV バックアップ仕様（UTF-8 BOM 付き）
一般ユーザーに分かりやすい CSV 単一形式で「アイテム」と「履歴」の両方を書き出し・復元します（保証書写真は端末内に保持）。

ヘッダー列：
`種別,ID,アイテムID,項目名,場所ID,周期数値,周期単位,次回予定日,前回実施日,メーカー,本体型番,消耗品型番,検索キーワード,保証終了日,費用(円),費用区分,メモ,作成日時`

- `種別` が `アイテム` の行 → `MaintenanceItem` として復元
- `種別` が `履歴` の行 → `MaintenanceLog` として復元

## 6. 収益化設計
- **無料**：全記録・プリセット・型番メモ・端末内写真・カレンダー・維持費集計・ローカル通知・CSV復元が無制限（下部バナー広告あり）。
- **買い切り Pro（仮: `¥480` / `com.hikuzawa.iemaintnote.pro`）**：バナー広告非表示＋CSVバックアップ書き出し。
