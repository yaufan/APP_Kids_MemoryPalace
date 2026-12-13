# 給 Claude 的專案規則（記憶小宮殿）

這份是這個專案的「記憶」。每個在這個專案裡工作的 Claude 都要照著做。它是「畫畫小鎮」（https://github.com/yaufan/APP_Kids_Paint）、「字母寵物」（https://github.com/yaufan/APP_Kids_Paint_for_learning_writing）、「動物小餐廳」（https://github.com/yaufan/APP_Kids_Cook）、「小卡認天下」（https://github.com/yaufan/APP_Kids_Card_Game）、「想一想樂園」（https://github.com/yaufan/APP_Kids_Brainstorming）、「眼尖尖大挑戰」（https://github.com/yaufan/APP_Kids_FalseCharge）、「迷宮小冒險」（https://github.com/yaufan/APP_Kids_maze）、「小小生活家」（https://github.com/yaufan/APP_Kids_live_circ）、「小小音樂家」（https://github.com/yaufan/APP_Kids_Music）、「心情小屋」（https://github.com/yaufan/APP_Kids_Feelings）、「晚安小鎮」（https://github.com/yaufan/APP_Kids_Goodnight）、「安全小隊」（https://github.com/yaufan/APP_Kids_Safety）、「ㄅㄆㄇ小火車」（https://github.com/yaufan/APP_Kids_Bopomofo）、「數數小農場」（https://github.com/yaufan/APP_Kids_Counting）、「動物動一動」（https://github.com/yaufan/APP_Kids_Move）和「拼拼樂工坊」（https://github.com/yaufan/APP_Kids_Puzzle）的兄弟 APP，技術和流程照那邊（畫風不同），這裡寫這個專案自己的事。程式的架構最接近數數小農場和拼拼樂工坊（Python 畫 SVG、ParentPass、休息時間、等語音念完、只跟第一根手指、拖東西用原始的手指事件），休息和家長頁照安全小隊和ㄅㄆㄇ小火車；有疑問先看那邊怎麼做。

## 和使用者合作
- **一律用繁體中文回覆**，用白話說明，少用技術名詞；要用的話順便解釋。
- 使用者用手機上的 Claude App 看對話，**打不開 artifact 連結**。圖片、影片、聲音、QR code 都用傳檔案的方式（SendUserFile）給。
- 設計階段：每個想法都畫成草圖（`docs/mockups/`）傳給使用者看，再問。
- 之後每做完一版：給示範影片片段、手機截圖、下載 QR code（和畫畫小鎮一樣）。
- 有要使用者決定的事，列出選項和我的建議，再問。
- 不要開 pull request，除非使用者要求。用了網路搜尋，回覆最後附「Sources:」和連結。

## 這個 APP
- 給 **2 歲半～6 歲**的小朋友，在台灣，國語為主：「記憶宮殿」（位置記憶法）遊戲。赤腹松鼠「松果」把東西藏進房子裡，每樣東西一句話、一個畫面（「香蕉在鞋櫃裡面睡覺！」）；燈暗、門關，小朋友幫松果想起來。練記住位置、說出方位詞、照路線一個一個想起來。對家長只說練到什麼，不說「變聰明」「提升記憶力」。
- 六個宮殿（0.1 全做，每個 4 個房間、每個房間地上 4 個藏東西的地方；0.2 起大的時候牆上多一個）：我的家（家長可以排）、阿嬤家（三合院）、動物園、城堡、海底、夜市。36 樣要記的東西（每個宮殿兩樣自己的）。
- 六種玩法：在哪裡？（點位置）、這裡有什麼？（小小兩張選一、中大三張選一，大有一張是藏在別處的）、照路線走一圈（中 3～4 站、大 4～6 站，大有時只說「下一站」）、**少了什麼？**（0.2，三個難度：看整個房間，燈關一下再打開，有一樣不見了，選圖片；小小 2～3 樣兩張、中 3～4 樣三張、大 4～5 樣三張再點它剛剛在哪裡）、**誰換位置了？**（0.2，中 3～4 樣、大 4～5 樣，點換了的兩樣）、**明天還記得嗎？**（0.2 取代 0.1 的自己藏，三個難度：小小藏 1 樣、中 1～2、大 2～3；**過了半夜之後第一次看到地圖才問**，小小兩張家具圖選一張；三天沒問就清掉；家長改了那個房間或換難度也清掉）。少了什麼和誰換位置了不算進剛剛好的數量和輕鬆記得住；偷看時「剛剛」的圖像照片一樣蓋在房間上三秒。
- 0.2 的房間：大的時候牆上多一個地方（位置號碼 4 `wallPlace`）；沒有門的家具有些有第二個地方（上面／下面，號碼 5～8 `secondPlace + slot`），中有時候、大常常用到，一個房間地上還是 4 個（另一樣家具那輪只是裝飾）。四季和天氣（只換背景，跟著日子：農曆過年前後各一週、12～2 月偶爾下雪、其他大多晴天偶爾下雨；家長可以關或固定一種）。
- 三個難度：小小（2 歲半～3 歲半：只用點、一個房間、2～3 樣、點錯一次就偷看）、中（3 歲半～4 歲半）、大（4 歲半～6 歲）。第一次打開時家長選年齡（`/hello`）。
- 數量自己慢慢加：小小 2→3、中 3→4、大 3→6；連續兩輪「輕鬆」（偷看不超過一次）多一樣，偷看一半以上少一樣，不少於 2；不告訴小朋友。家長可以關掉、固定數量。
- 方位詞：小小裡面、上面（輕鬆到 3 樣再加下面）；中加下面、旁邊、後面、前面；大加中間；「左邊、右邊」只在大、預設關，打開時畫面上有箭頭。每次找到都再說一次方位詞。
- 好笑的樣子（睡覺、跳舞、發抖、洗澡、偷看）和一般的大約一半一半，預設打開、家長可以關；神明桌不搞笑。
- 不會失敗：沒有分數、倒數、錯誤音；點錯門晃一下「咦？」，中大先給提示，再錯對的門開一條縫（偷看一下）；偷看過的最後再問一次，一輪一定在全部找回來時結束。
- 家長看到的是溫和的進度（「輕鬆記得住 3 樣；有時候 4 樣（上週是 3 樣）」），不是百分比或排名；還有常說的方位詞、「我們做了」的回真實生活卡。0.2 的「看進步」頁：這個月和上個月「一次記得住幾樣（沒偷看）」的小圖、最常偷看的方位詞和在家玩的點子（只存在手機裡、不通知、小朋友看不到）。
- 回真實生活卡 30 張，每輪玩完和休息時出一張（小小只出在同一個房間當面藏的那幾張）。
- 設計在 [docs/design.md](docs/design.md)，改設計時一起改它；草圖在 `docs/mockups/`；圖和程式的約定在 [docs/art.md](docs/art.md)。
- 畫風：**三種可愛的畫風，每兩個宮殿一種**（使用者選的選項 B）：圓圓紙箱屋（我的家、阿嬤家）、氣球屋（動物園、夜市）、刺繡布章（城堡、海底）。松果、要記的東西、地圖和按鈕用中性的柔和粉彩。都要圓、粉彩、大眼睛、紅臉頰、家具有臉、沒有黑色粗框，和兄弟 APP 的畫風**不一樣**。
- 每次玩多久由家長設定（**預設 30 分鐘**，可選 10／15／20／30／45／60），家長模式寫著國健署的建議（2 歲以上每天看螢幕不超過 1 小時）。時間到了正在玩的那一輪可以玩完（最多再 2 分鐘），松果鑽回樹洞睡覺，說「換你去做了！去找找家裡的東西放在哪裡吧！」。
- 免費版：只有「我的家」，玩「在哪裡？」「這裡有什麼？」「少了什麼？」，四季和天氣也有；完整版：其他五個宮殿、照路線走、誰換位置了、明天還記得嗎、排我的家。還沒開的宮殿在地圖上是關著的門，小朋友點了松果只說「這裡還沒開門喔」，不會看到購買畫面。購買只在家長模式。測試版先全部打開（`Settings.full`）。
- 技術名稱：Flutter 專案 `memory_palace`、applicationId `com.yaufan.memorypalace`、APK `memory-palace-版本-arm64.apk`、簽章環境變數 `MEMORY_PALACE_KEYSTORE`（密碼 `MEMORY_PALACE_KEYSTORE_PASSWORD`）。
- 資安：不接受別的 APP 傳來的頁面（`flutter_deeplinking_enabled` 關掉、`overridePlatformDefaultLocation`），家長模式只能從家長關卡進去（`ParentPass`），不要任何權限（不用相機：「我的家」用現成的房間和家具排）。
- 不連網、不定位、沒有廣告、沒有帳號。以後上架要收費：免費下載一部分，一次買斷完整版，購買只在家長模式（要過家長關卡）。
- 每個動作都要有音效，全部用程式合成（新的聲音用自己的亂數種子，舊的聲音一模一樣）；每個宮殿一首音樂，關燈找東西時換成同一首的慢、小聲版本。
- 授權：非商業使用（`LICENSE`），中英文版本；別人做的部分（字型）在 `NOTICE.md`。
- 名稱：記憶小宮殿。GitHub：https://github.com/yaufan/APP_Kids_MemoryPalace

## GitHub Actions
- 工作流程（照小小生活家；第一次放上 main 前要先問）：
  - `app.yml`（App）：推到 `main` 而且改到 `app/**` 時跑分析、全部測試（含完整流程）、打包 APK，約 15～20 分鐘。
  - `release.yml`（Release）：推到 `main` 而且改到 `app/pubspec.yaml`、`CHANGELOG.md` 或它自己時，版本還沒發布過就打包三個 APK 放上 Releases，約 20 分鐘；版本沒變約 1 分鐘。
  - `cleanup.yml`：手動，刪舊的建置檔案，約 1 分鐘。
- 推工作分支（`claude/...`）不會啟動任何工作流程。
- 簽章：和畫畫小鎮用**同一把測試金鑰**（別名 `kidspaint`），Secrets 名稱一樣：`ANDROID_KEYSTORE_BASE64`、`ANDROID_KEYSTORE_PASSWORD`，要放在這個專案的 Actions → Secrets → Repository secrets。指紋 `TEST_KEY_SHA256` 寫在工作流程裡。以後上架要換成正式的上傳金鑰。
- 發新版本：`app/pubspec.yaml` 的 `version`、`app/lib/app/version.dart` 的預設值、`CHANGELOG.md` 最上面一段（`## 版本 …`）三個要一致（`test/version_test.dart` 檢查）。
- **任何會啟動 Actions 的動作，都要先問使用者，等使用者同意才做**，問的時候說清楚四件事：
  1. 會跑哪些工作流程。
  2. 這次大約用掉幾分鐘。
  3. 這個月目前用了多少。
  4. 跑完大約還剩多少。

  規則和畫畫小鎮的 `CLAUDE.md` 一樣；那個帳號每月 2,000 分鐘是所有私有專案共用的，Mac 主機的 1 分鐘算 10 分鐘。

## Git
- **發布新版本、做成可以安裝的 APK、給下載 QR code**：照 skill `release-kids-app`（`.claude/skills/release-kids-app/SKILL.md`），兄弟 APP 共用同一份。
- 在系統指定的 `claude/...` 工作分支上開發，commit 完就推這個分支。
- commit 訊息用英文寫清楚改了什麼和為什麼，結尾加系統要求的署名行。不要寫模型名稱。
- 不能 commit：金鑰、密碼、不公開的文件、`__pycache__`。

## 和畫畫小鎮共用的做法（開始寫程式時照著做）
- Flutter 3.47.8、Riverpod、flutter_svg、audioplayers、flutter_tts。存檔是一個 JSON 檔（`app/lib/core/store.dart`），沒有用 drift，所以本機跑測試**不用** sqlite 那段，直接 `flutter test`。
- 觸控：用原始的手指事件（`Listener`），手指一碰就畫。不要用拖曳手勢，它要移動 36 點才開始，小朋友短短的一筆會不見。
- 圖和聲音都用程式產生（SVG 用 Python 畫；聲音用 numpy 合成），不用別人的素材。
- 本機測試：在 `app/` 裡 `flutter test`（不含 `test/flow_test.dart`），`flutter analyze` 要零問題。以後加了 drift，才照畫畫小鎮的 `tools/run_tests.sh`（pubspec 的 sqlite 那段不能 commit）。
- 完整流程和截圖：`flutter test test/flow_test.dart`，截圖在 `app/build/screenshots/`。
- 示範影片（每一版都要給使用者）：在 `app/` 裡 `flutter test test/demo/demo_video_test.dart --dart-define=DEMO=true`（約 5～10 分鐘，要 ffmpeg），再在專案根目錄 `python3 tools/demo_audio.py` 把背景音樂和音效混進去。輸出 `app/build/demo/demo.mp4`；`chapters.txt` 是每一段開始的格數（每秒 10 格），用來剪新功能的片段。

## 程式在哪裡
- `app/lib/core/`：內容（`content.dart`：難度 `Level`、畫風 `Style`、宮殿 `Palace`、玩法 `Mode`（`whole` 是少了什麼和誰換位置了）、方位詞 `Word`、家具 `FurnitureData`（第二個地方 `Second`）、房間 `RoomPlan`（牆上 `WallPlace`、`Sky`、窗戶）、藏東西的地方 `HidePlace` 和 `placeIn`／`hitOf`（位置號碼 0～3 家具、4 牆上、5～8 第二個地方）、36 樣東西 `Thing`、30 張卡 `LifeCard`；`furniture_data.dart` 和 `palace_data.dart` 是 `design/art` 產生的，不要手改）、出題和找東西（`rounds.dart`：這一輪每個房間用哪些地方 `layoutFor`（牆上、第二個地方）、選位置 `pickSpots`、選東西 `pickThings`（不重複、不相像、不用正在用的）、好笑的樣子、`buildRound`、這裡有什麼的選項、少了什麼的選項 `missingChoices`、`Hunt`（點對、提示、偷看、再問一次、路線的順序、大的「下一站」）、`WholeHunt`（少了什麼、誰換位置了）、`SelfHide`（明天還記得嗎，`countFor`））、四季和天氣（`seasons.dart`：農曆過年的表 `lunarNewYear`、`weatherOn`、`weatherFor`）、剛剛好的數量（`level.dart` 的 `Pace`）、松果說的話（`speech.dart`：方位詞放後面、語音永遠拿不到阿拉伯數字）、存檔的東西（`game.dart`：設定（`seasons`；0.1 的存檔讀進來時打開新的玩法）、我的家 `HomeLayout`、明天還記得嗎 `Hidden` 和過了半夜才問 `toAsk(now)`、三天沒問清掉 `forgetOld`、`RoundLog` 和 `Remembered`（輕鬆記得住）、看進步 `bestByDay`／`usual`／`peekedWords`（偷看的方位詞 `peeks` 存兩個月）、方位詞、日記、今天、休息、這次玩了多久 `Sitting`、家長關卡的鎖 `GateLock`）、聲音（`sounds.dart`：`soundContext` 走媒體音量、`_switching` 音樂排隊、`Music.of(palace, dark:)`）、語音（只準備一次、只念最新的一句、背景不念）、存檔、`providers.dart`（`roundBusyProvider` 正在玩的一輪，誰開始誰結束）。
- `app/lib/app/`：路由和休息時間（`app.dart`：`RestGuard`，家長關卡、家長模式、第一次選年齡和背景的時間不算，正在玩的一輪最多再 2 分鐘，家長模式留在背景就回地圖；回到 APP 時在地圖上就看要不要問明天還記得嗎（`_recall`、`askNow`：過了半夜、一天一次）；每個畫面包 `BackKey`）、顏色（`theme.dart`）、所有的字（`strings.dart`）、共用元件（`widgets.dart`：`Pressable`、`Pickable`（點或拖，拖到哪裡放開 `onDrop`）、`SquirrelSays`、`ThingCard`、`DashedRing`、`speak`、`HushOnLeave`、`Later`、`BackKey`、`WithMusic`）、`map_layout.dart`（`design/art/ui.py` 產生）。
- `app/lib/features/`：第一次選年齡（`hello/`）、地圖和玩法選單（`map/`，過了半夜第一次出現時若有藏的就去 `/ask`；六種玩法時卡片小一點）、玩的畫面（`play/`：`play_screen.dart` 藏東西、關燈、六種玩法（少了什麼和誰換位置了是燈關一下再打開、「剛剛」的圖蓋在房間上）；`room_view.dart` 房間、牆上、第二個地方、家具三層、門的開關、燈、天氣、東西的好笑動作，`PlacePicture` 一個地方的大圖）、明天還記得嗎（`ask/`：又見面了、小小兩張圖）、休息（`rest/`）、家長關卡和家長模式（`parent/`：`ParentIdle` 5 分鐘沒碰就關、`parentGateShowing`；`parent_screen.dart` 含四季和天氣、排「我的家」`HomeArranger`；`grow_page.dart` 看進步和小圖 `GrowChart`）。
- 圖：`design/art/`（`kit.py` 三種畫風和中性的畫法、`furniture.py` 約 100 樣家具和資料（第二個地方 `second`）、`rooms.py` 宮殿和房間背景（牆上 `WALLS`、窗戶 `WINDOWS`、室外 `OUTDOOR`、過年 `newyear`）、`things.py`、`squirrel.py`、`ui.py`、`icon.py`；`build.py all`、`sheet`、`fluttercheck`），約定在 `docs/art.md`。聲音：`design/sounds/make_sounds.py`（49 個檔，README 有每一個）。
- 測試：`rules_test`（房間和位置不重疊、選位置和東西、方位詞照難度、路線順序、這裡有什麼只有一個對的、偷看和再問、剛剛好的數量、輕鬆記得住、明天還記得嗎（過半夜、三天、清掉、牆上）、牆上和第二個地方、少了什麼和誰換位置了、農曆過年的表和天氣、看進步、存檔、松果的話）、`art_test`、`safety_test`（權限、深層連結、不備份、語音引擎、CI、家長關卡、免費版、家長關掉的）、`version_test`、`screens_test`（玩的時間、背景、時鐘往回調、正在玩的一輪和它的主人、關掉再打開、休息、家長模式和關卡自己關、關卡的鎖、國健署、返回鍵、語音、手指、拖、卡片關掉、好笑的樣子、左右和箭頭、下次再問、過午夜、偷看、聲音開關、關燈的音樂、音樂排隊、360×640；0.2：明天還記得嗎（同一天不問、過半夜問、背景過夜、小小兩張圖、三天）、少了什麼和誰換位置了（快點兩下）、看進步、四季、六種玩法的卡片）、`flow_test`（手機和平板：選年齡、六個宮殿、每個難度的每種玩法、過年和下雪、明天還記得嗎、家長模式（看進步、四季）、排我的家（含新家具）、休息；截圖在 `build/screenshots/`）、`demo/demo_video_test.dart`（`--dart-define=DEMO=true`，再 `python3 tools/demo_audio.py`）。`test/play.dart` 是測試和示範影片共用的「小朋友怎麼玩」。

## 目前的狀態（2026-12-13）
- **0.2.0 做好了、還沒發布**（在工作分支 `claude/relaxed-albattani-6mbwpz`；推 `main` 會跑 App 和 Release，**要先問使用者、等使用者同意**）。使用者看過 0.2 的草圖，十個問題都照建議（`docs/design.md`「0.2.0 做了什麼」）。做了：少了什麼？、誰換位置了？、明天還記得嗎？（取代自己藏）、牆上的位置、一樣家具兩個地方、「我的家」多 10 樣家具、四季和天氣、家長看進步，三個新聲音（`lights_on`、`swap`、`hello_again`）。和草稿不一樣的地方：少了什麼和誰換位置了的大是 4～5 樣（一個房間最多 5 個地方）；第二個地方只做沒有門的家具（上面、下面）。本機分析、單元和畫面測試、手機和平板的完整流程、示範影片都跑過。
- 0.2 還沒在真手機上試過：燈關一下再打開的節奏、「剛剛」的圖蓋在房間上好不好比較、雨和雪會不會讓小朋友分心、過年的燈籠擋不擋到牆上的東西、小小兩張家具圖好不好認、過了半夜回到 APP 時「又見面了」有沒有出現、新聲音好不好聽。
- **0.1.0 已發布**（2026-12-13）：Releases 有三個 APK，App 和 Release 都成功；Secrets 加好了。
- 2026-12-13 發布前做了一次程式檢查（兄弟 APP 的規則都對過一遍），修了：
  - 找到一樣東西、東西跳出來的時候再點一下，會被當成下一題的答案（小小直接偷看、少一樣）；「這裡有什麼？」下一題的圖片提早出現。現在等下一題問了才算（`PlayScreenState._revealing`）。
  - 平板上玩的畫面只占左上角一塊手機大小，現在照手機的比例放大、放在中間（下面的圖片不會被切掉）；拖東西時圖片跟著手指，不會跑得比手指快（`Pickable` 用自己的座標）。
  - 手機時間往回調會讓休息提早結束；現在休息跟著往回移，關掉 APP 時調的也最多再休息一小時，不會鎖住（`RestGuard._clockBack`）。
  - 休息畫面的回真實生活卡過了半夜會換一張、記到隔天；現在同一張、記在出現的那天。
  - 小板凳、小水池、塑膠椅、企鵝點的範圍太小（約 35 點），現在每個地方至少 60×56（`furniture.py` 的 `HIT_W`、`HIT_H`）。
  - 自己藏的問題只在 APP 真的重開時問，留在背景過夜就不問；現在離開十分鐘以上回到地圖也會問（`RestGuard._openedAgain`；0.2 改成過了半夜回到地圖就問，`_recall`）。
- 使用者 2026-12-12 選了畫風：選項 B（每兩個宮殿一種）。
- 0.2 的草圖在 `docs/mockups/11_`～`18_`、`0.2_總覽.png`（`make_mockups_02.py` 用 `design/art` 真的圖畫的）。
- 還沒在真手機上試過：門開關和「開一條縫」的樣子、關燈的顏色、小手機上家具和東西夠不夠大、拖東西的手感、TTS 念方位詞（「鞋櫃裡面」）和量詞、聲音好不好聽（做的時候沒辦法用耳朵聽）、震動模式下的聲音、2 歲半的小朋友點不點得到。
