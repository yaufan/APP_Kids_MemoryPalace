# design/art：記憶小宮殿的圖

Three cute styles, one per pair of palaces (the user's option B): 紙箱屋 (`box`: 我的家, 阿嬤家),
氣球屋 (`balloon`: 動物園, 夜市) and 刺繡布章 (`stitch`: 城堡, 海底), plus a neutral `soft` look for
松果, the 36 things and the shared pictures. The contract with the app is `docs/art.md`.

## Build
```
python3 build.py all            # rooms (with the furniture and the two Dart data files), things, squirrel, ui; then check
python3 build.py rooms          # one module
python3 build.py check          # flutter_svg's rules on every SVG
python3 build.py sheet OUT.png box     # a contact sheet (all, or one folder)
python3 build.py fluttercheck   # draw every file with the real flutter_svg and with Chromium, and compare
python3 icon.py preview OUT.png # the app icon
python3 icon.py export          # writes the Android and iOS icons
```
Needs Python 3 (Pillow, numpy for fluttercheck), Node.js with Playwright's Chromium, Flutter at
/home/user/flutter/bin.

## Draw
```python
import kit
kit.start(); kit.STYLE = "balloon"           # a new picture, in a style
o = kit.piece(kit.rr(-30, -60, 60, 60), kit.PINK, shade=2)   # a rounded shape in the style (made pastel)
o += kit.kface(0, -30, .6)                   # a face on the furniture
kit.write("balloon/f_x", 80, 80, kit.group(o, 40, 70))       # checks the rules, then writes
```
Shapes: `rr` (cute corners), `ell`, `circ`, `poly`, `smooth`, `blob`, `dome`. Every "random" choice is
a hash of its input, so each run writes the same files.

## Add a piece of furniture
Write its drawing in `furniture.py` (feet at 0, 0; `back`, and `front` / `door` if it has them), add it
to the catalog with its word, size, the thing's centre and the door's box, put it in a room in
`rooms.py`, then `python3 build.py rooms` and run `flutter test test/rules_test.dart test/art_test.dart`.
