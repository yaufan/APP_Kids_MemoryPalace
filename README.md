# 記憶小宮殿

給 **2 歲半～6 歲**的小朋友，在台灣，國語為主：「記憶宮殿」遊戲。赤腹松鼠「松果」把東西藏進房子裡，每樣東西一句話、一個好笑的畫面（「香蕉在鞋櫃裡面睡覺！」）；燈暗下來、門關起來，小朋友幫松果想起來東西在哪裡。練記住位置、說出位置（裡面、上面、後面……），和照路線一個一個想起來。不打分、不倒數，想不起來就偷看一下。

- 設計：[docs/design.md](docs/design.md)，草圖在 `docs/mockups/`；圖和程式的約定在 [docs/art.md](docs/art.md)。
- 和「畫畫小鎮」「字母寵物」「動物小餐廳」「小卡認天下」「想一想樂園」「眼尖尖大挑戰」「迷宮小冒險」「小小生活家」「小小音樂家」「心情小屋」「晚安小鎮」「安全小隊」「ㄅㄆㄇ小火車」「數數小農場」「動物動一動」「拼拼樂工坊」是兄弟 APP：同一個作者、同一套技術、不同畫風。
- 不連網、不定位、沒有廣告、沒有帳號、不要任何權限。

## 下載（Android）
- 最新版：[Releases](https://github.com/yaufan/APP_Kids_MemoryPalace/releases/latest)，一般手機下載 `memory-palace-版本-arm64.apk`。
- 用手機掃描 [docs/download-qr.png](docs/download-qr.png)。

## 目前進度
- 0.1.0（測試版）：地圖和六個宮殿（我的家、阿嬤家、動物園、城堡、海底、夜市，每個四個房間）、四種玩法（在哪裡？、這裡有什麼？、照路線走一圈、自己藏）、三個難度、數量自己慢慢加、方位詞、偷看一下、好笑的樣子、30 張回真實生活卡、休息時間、家長關卡和家長模式（溫和的進度、排「我的家」）、音樂和音效、APP 圖示。三種可愛的畫風：紙箱屋、氣球屋、刺繡布章。
- 0.2.0（做好了、還沒發布）：新的玩法「少了什麼？」「誰換位置了？」；「自己藏」變成三個難度都有的「明天還記得嗎？」（過了半夜才問）；大的牆上位置、一樣家具兩個地方（床上面和床下面）、「我的家」多 10 樣家具、四季和天氣、家長看進步。版本紀錄在 [CHANGELOG.md](CHANGELOG.md)。

## 程式和素材在哪裡
- `app/`：Flutter 程式。`lib/core/` 是內容（`content.dart`）、出題和找東西的規則（`rounds.dart`）、剛剛好的數量（`level.dart`）、松果說的話（`speech.dart`）、存檔和設定（`game.dart`）、聲音和語音；`lib/app/` 是路由、休息時間和共用的元件；`lib/features/` 是地圖、玩的畫面（`play/`）、明天還記得嗎（`ask/`）、休息、家長模式（含看進步 `grow_page.dart`）；`lib/core/seasons.dart` 是四季和天氣。
- `design/art/`：用 Python 畫的圖，`python3 build.py all` 全部重畫，`fluttercheck` 用真的 flutter_svg 比對；`icon.py` 是 APP 圖示。
- `design/sounds/make_sounds.py`：合成全部的音樂和聲音。
- 測試：在 `app/` 裡 `flutter test`；完整流程 `flutter test test/flow_test.dart`，截圖在 `app/build/screenshots/`；示範影片 `flutter test test/demo/demo_video_test.dart --dart-define=DEMO=true`，再 `python3 tools/demo_audio.py`。

## 授權
- 非商業使用授權：自己、家人使用，或學校、非營利團體的教學，都可以免費使用、修改、分享，要註明出處。
- 商業用途（販賣、收費、廣告、上架）要先取得作者書面同意。也不可以拿來訓練 AI。
- 細節見 [LICENSE](LICENSE)；別人做的部分（字型）見 [NOTICE.md](NOTICE.md)。
