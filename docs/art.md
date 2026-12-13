# 圖和程式的約定（記憶小宮殿）

全部的圖都是 `design/art/` 的 Python 畫的 SVG，放在 `app/assets/art/`，App 用 flutter_svg 畫。字都不畫在圖裡，由 App 用字型（jf open 粉圓）寫上去。

## 三種可愛的畫風，每兩個宮殿一種（使用者選的選項 B）
| 畫風 | 宮殿 | 資料夾 | 怎麼畫（`design/art/kit.py`） |
|---|---|---|---|
| 圓圓紙箱屋 | 我的家、阿嬤家 | `box/` | 粉彩廣告顏料塗在紙箱上：同一個形狀往下移 3.4 畫成牛皮紙色的切口，裡面用 clipPath 畫一排細直線（紙箱的波浪）；上面的顏料用 clipPath 放 1～3 塊淡一點的刷痕。 |
| 氣球屋 | 動物園、夜市 | `balloon/` | 吹起來的氣球：斜的漸層（左上亮、右下暗），clipPath 裡一條彎彎的白色長亮光和一個小亮點，寬的東西每 46 單位一條淡淡的扭痕，外面一圈同色系的細邊。 |
| 刺繡布章 | 城堡、海底 | `stitch/` | 平塗的顏色，clipPath 裡很多條細細的斜絲線（一條路徑畫完），外面一圈粗一點、深一點的包邊，再疊一圈淡色的短虛線針腳。 |
| 中性（soft） | 松果、36 樣東西、地圖、按鈕和小圖 | `things/`、`squirrel/`、`ui/` | 粉彩的柔和漸層、一個小亮點、細細深一點的邊，沒有紙箱、氣球或繡線的質感，放在三種宮殿裡都合適，要記的東西也比較跳出來。 |

共同點：圓角至少是短邊的三成；顏色混兩成白變粉彩；大眼睛（每隻眼睛兩個亮點）、紅臉頰；**家具也有臉**；沒有黑色粗框。地圖上的六個宮殿小圖（`ui/palace_*`）用各自宮殿的畫風。

## flutter_svg 的規則
只用路徑（`<path>`；圓也寫成路徑，虛線才會從同一個地方開始）、線性和放射漸層、`clipPath`、透明度、移動旋轉縮放、虛線。不用 `filter`、`mask`、`pattern`、`style`、`text`、`image`、`circle`、`ellipse`。每個檔案小於 90 KB、viewBox 從 0 0 開始、每個 url(#) 都找得到。`python3 build.py check` 檢查這些，`python3 build.py fluttercheck` 用真的 flutter_svg 和 Chromium 各畫一次比對。

## 房間和家具（`rooms.py`、`furniture.py`）
- 一個房間是 400 × 300 單位：上面是牆（或天空、海水），地板線在 y 190；家具站在 y 268，四個位置（slot）的中心在 x 62、154、246、338，每個位置最多 88 寬（家具加上藏的東西）。
- **每樣家具就是一個藏東西的地方，有一個方位詞**（裡面、上面、下面、旁邊、後面、前面、中間）；旁邊的家具記著東西在左邊還是右邊（大難度家長打開左右時說「左邊」「右邊」）。
- 家具的圖分成最多三層：`f_<id>`（後面那層：櫃子和它黑黑的裡面、容器的開口）、`f_<id>_front`（有的：東西前面那層，例如籃子的前面、寶箱的前面）、`f_<id>_door`（有的：門或蓋子）。App 依序畫：藏在下面、後面的東西 → 後面那層 → 其他東西 → 前面那層 → 門。門的三個狀態（關、開一條縫、打開）由 App 轉：側門繞左邊轉，蓋子繞下邊轉；寶箱的東西開蓋時往上冒出來。
- `furniture.py` 寫 `app/lib/core/furniture_data.dart`、`rooms.py` 寫 `palace_data.dart`（都不要手改）：每樣家具的圖、東西的中心和大小、手指點得到的範圍、門的位置，都從位置點（slot 中心、地板線）算起。`rules_test` 檢查每個房間的範圍不重疊、在房間裡、夠大，「我的家」任何兩樣家具放在相鄰的位置也不重疊。
- 「我的家」可以排的房間（玄關、客廳、廚房、臥室、浴室、陽台）和家具清單（31 樣：0.1 的 21 樣＋0.2 的嬰兒床、和室桌、微波爐、飲水機、電風扇、繪本架、雙層床、曬衣架、魚缸、按摩椅）也在 `rooms.py`。新家具的畫法來自 `docs/mockups/make_mockups_02.py`，搬到 `furniture.py`；每樣點得到的範圍至少 60 × 56（`HIT_W`、`HIT_H`）。
- **一樣家具兩個地方**（0.2）：`furniture.py` 的 `F(..., second=(方位詞, 東西的位置, 大小, split))`，只給沒有門的家具，只有「上面」「下面」。`split` 是兩個地方用到時手指範圍上下分開的那條線（從地板線算起，負的往上）；`split_hits` 算兩塊，`check_layers` 檢查兩塊不重疊、夠大。Dart 裡是 `FurnitureData.second`（`Second`），位置號碼 5～8（第 1～4 個家具的第二個地方）。
- **牆上的位置**（0.2，大）：`rooms.py` 的 `WALLS`（每個房間背景一個：架子、時鐘、樹枝、相框、燈籠、大泡泡，和東西的中心）、`WALL_KINDS`（方位詞、東西畫在前面還是後面）。圖是 `<畫風>/w_<種類>.svg`；位置號碼 4（`wallPlace`）。`check_walls` 檢查牆上的東西不碰到那個房間的家具；「我的家」的房間不管排什麼家具都不碰到。
- **天氣**（0.2）：`rooms.py` 的 `WINDOWS`（室內房間的窗戶玻璃，雨和雪只下在這裡）和 `OUTDOOR`（整片天空，x 10～390、y 10～190）；Dart 是 `RoomPlan.sky`、`RoomPlan.windows`。雨和雪由 App 用 `CustomPainter` 畫（點不到）；過年是 `<畫風>/newyear.svg`（一串燈籠和兩個紅色菱形，沒有字），蓋在房間上面。

## 其他檔案
- `things/`：36 樣東西，48 × 48 置中，每樣兩張：醒著和 `_sleep`。跳舞、發抖、洗澡、偷看由 App 動。
- `squirrel/`：松果 `smile`、`talk`、`happy`、`sleep`、`oops`（100 × 130，腳在下面），`curl`（80 × 60，在樹洞裡睡覺）。
- `ui/`：`map`（390 × 640）、`palace_*`（120 × 110）、`door_closed`（完整版的宮殿門關著）、`nut`、`tree`、`moon`、`star`、`basket`、`footprint`、`arrow_left`、`arrow_right`、`sun`（「又見面了！」）、`mode_*`（六種玩法：0.2 加 `mode_missing`、`mode_swap`，`mode_self` 多了月亮）、`card_*`（回真實生活卡）。`ui.py` 同時寫 `app/lib/app/map_layout.dart`（六個宮殿在地圖上的位置）。

## APP 圖示
`design/art/icon.py`：圓圓的紙箱屋，門開一條縫透出暖暖的光，門口睡著一根香蕉，松果站在旁邊。`python3 icon.py preview OUT.png` 看（和兄弟 APP 的圖示放在一起），`python3 icon.py export` 寫進 Android 和 iOS。
