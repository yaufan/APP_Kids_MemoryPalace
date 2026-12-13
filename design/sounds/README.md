# design/sounds：記憶小宮殿的聲音

`make_sounds.py` makes every sound from sine waves and noise (numpy): nothing recorded, nothing
downloaded. It writes `app/assets/sounds/*.wav`; a fixed seed per sound, so each run writes the same
files. There is no error sound: a miss is a soft knock on the door (docs/design.md 「做錯的時候」).

    python3 design/sounds/make_sounds.py              # all
    python3 design/sounds/make_sounds.py close open   # only these
    python3 design/sounds/make_sounds.py preview OUT.m4a

## Music (16,000 Hz, seamless loops of 18 to 28 s)
| file | where |
|---|---|
| `music_map.wav` | the map, the first page |
| `music_home.wav` | 我的家: xylophone and recorder |
| `music_grandma.wav` | 阿嬤家: plucked like a 月琴 |
| `music_zoo.wav` | 動物園: a bouncy marimba |
| `music_castle.wav` | 城堡: a little trumpet |
| `music_sea.wav` | 海底: harp and bubbles |
| `music_market.wav` | 夜市: busy, with a shaker |
| `music_<palace>_dark.wav` | the same tune with the lights out: slower, softer, on a music box (6 files) |
| `music_rest.wav` | the rest: a music-box lullaby |

## Short sounds (22,050 Hz)
| file | when |
|---|---|
| `tap.wav` | any button |
| `place.wav` | 松果 sets a thing down: 「咚」 |
| `close.wav` | a door shuts: 「喀」 |
| `open.wav` | a door opens: 「咿呀」 |
| `dim.wav` | the lights go down: 「呼～」 |
| `crack.wav` | the right door opens a crack (偷看一下): a small 「叮」 |
| `found.wav` | found: three notes going up |
| `chirp.wav` | 松果: 「吱吱」 |
| `rustle.wav` | 松果 rummaging for the next thing |
| `huh.wav` | 「咦？」 after a miss (never an error sound) |
| `wobble.wav` | the wrong place wobbles: a very soft 「咚咚」 |
| `whoosh.wav` | to another room |
| `basket.wav` | the route: a thing into the basket |
| `done.wav` | a round done |
| `card.wav` | a 回真實生活 card |
| `night.wav` | the rest begins |
| `boing.wav` | 皮球, 蘋果, 珍珠, 彈珠 |
| `quack.wav` | 小鴨 |
| `jingle.wav` | 鑰匙, 鈴鐺 |
| `pop.wav` | 雨傘 |
| `squeak.wav` | 襪子, 鞋子, 熊熊, 手套 |
| `clink.wav` | 杯子, 湯匙, 眼鏡, 水壺, 牛奶, 珍珠奶茶 |
| `beep.wav` | 小汽車, 遙控器 |
| `crunch.wav` | 香蕉, 餅乾, 番薯, 紅蘿蔔, 小魚乾 |
| `page.wav` | 書 |
| `swish.wav` | 帽子, 牙刷, 毛巾, 梳子, 斗笠 |
| `sparkle.wav` | 皇冠, 魔法棒, 海星 |
| `wood.wav` | 積木, 蠟筆 |
| `snore.wav` | asleep (the silly pose) |
| `brr.wav` | shivering in the fridge, on the ice |
| `splash.wav` | a bath in the rice cooker, the tub, the pool |
| `dance.wav` | dancing |
| `lights_on.wav` | 少了什麼？, 誰換位置了？: the lights come back on (0.2) |
| `swap.wav` | 誰換位置了？: two things trade places, and go back (0.2) |
| `hello_again.wav` | 明天還記得嗎？: 「又見面了！」 (0.2) |
