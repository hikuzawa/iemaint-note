# 家メンテノート（IeMaint Note）

家の「次にやること」と「消耗品の型番」を1つにまとめる、**完全ローカル保存・維持費0円（サーバーDB不要）** の北欧ホームケア手帳 iOS アプリ（Flutter）。

## 主な機能（v1.0）
- **ホーム（住まいのコンディション）**：「今週やること」「今月」の件数サマリー＋緊急度別カード（**1タップ「完了」** で次回予定日を自動更新）＋今月の住まい維持費ミニカード
- **場所・カテゴリ別一覧**：キッチン / 浴室・洗面 / リビング / 空調・換気 / 防災備蓄 / 家電・保証（編集・追加可能）の横スクロールフィルタ＋残り日数プログレスバー＋アイコン併用ステータスバッジ＋キーワード検索
- **アイテム詳細＆型番メモ**：本体型番・適合消耗品型番のコピーボタン、**Amazon / 楽天再購入リンク**、保証終了日バッジ、**保証書・領収書写真の端末内保存**、実施履歴タイムライン
- **定番プリセットからクイック追加**：エアコン掃除・洗濯槽・浄水器・レンジフード・非常水など15種の定番メンテをチェック式で一括登録＋カスタム登録/編集
- **維持費・予定カレンダー（コストタブ）**：月間メンテ予定カレンダー（日曜／月曜始まり切替可）＋年間維持費のカテゴリ別グラフ（消耗品・フィルター / 防災備蓄の入替 / 清掃・洗剤・メンテ / 修理・部品交換）
- **設定＆収益化**：
  - ローカルリマインド通知（通知時刻・事前リマインド日数・期限超過再通知）
  - **基本機能無料**（控えめな下部バナー広告あり）＋ **買い切り Pro（¥480 / `com.hikuzawa.iemaintnote.pro`）** で **バナー広告非表示 ＋ CSVバックアップ書き出し** を解放（CSV復元は無料でも利用可・家族共有機能および JSON 形式は非搭載）

## 技術スタック
- Flutter (`3.44.9` / Dart `^3.10.4`)・コード生成ゼロ
- 状態管理・永続化：`provider` + `shared_preferences`（完全オフライン）
- 写真保存：`image_picker` + `path_provider`（`<appDocDir>/iemaint_photos/`）
- バックアップ：`csv` + `share_plus` + `file_picker`（UTF-8 BOM 付き CSV のみ）
- 通知：`flutter_local_notifications` + `timezone`（`Asia/Tokyo`）
- 収益化：`google_mobile_ads` + `app_tracking_transparency` + `in_app_purchase` + `in_app_review`

## テスト・解析
```bash
flutter pub get
flutter analyze
flutter test
```

## リリースビルド（任意環境変数）
アフィリエイトタグや本番広告IDはソースに埋め込まず、ビルド時に `--dart-define` で注入します。
```bash
flutter build ios --release --no-codesign \
  --dart-define=ADMOB_BANNER_IOS=ca-app-pub-.../... \
  --dart-define=AMAZON_ASSOCIATE_TAG=yourtag-22
```

## 仕様ドキュメント
デザインシステム・データモデル・CSV仕様の詳細は [docs/SPEC.md](docs/SPEC.md) を参照してください。
