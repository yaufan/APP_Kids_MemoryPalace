// Written by design/art/rooms.py (python3 build.py rooms): do not edit by hand.
part of 'content.dart';

/// Each palace's rooms, in route order: the room, its background and the furniture in slots 1 to 4.
const palaceRooms = <Palace, List<RoomPlan>>{
  Palace.home: [
    RoomPlan('entry', '玄關', 'box/bg_home_entry', ['shoe_cabinet', 'plant', 'stool', 'front_door'], wall: WallPlace('架子', Word.on, art: 'box/w_shelf', box: (52, 53, 88, 38), thing: (96, 44, 30), hit: (62, 20, 68, 58)), sky: Sky.indoor),
    RoomPlan('living', '客廳', 'box/bg_home_living', ['lamp', 'sofa', 'tv_stand', 'bookcase'], wall: WallPlace('時鐘', Word.on, art: 'box/w_clock', box: (273, 51, 54, 54), thing: (300, 40, 30), hit: (266, 16, 68, 58)), sky: Sky.indoor, windows: [(174, 54, 52, 38)]),
    RoomPlan('kitchen', '廚房', 'box/bg_home_kitchen', ['fridge', 'rice_cooker', 'dining_table', 'cupboard'], wall: WallPlace('相框', Word.behind, art: 'box/w_frame', box: (242, 41, 70, 58), thing: (300, 42, 30), hit: (266, 18, 68, 58), before: true), sky: Sky.indoor, windows: [(174, 50, 52, 38)]),
    RoomPlan('bedroom', '臥室', 'box/bg_home_bedroom', ['wardrobe', 'bed', 'toy_box', 'desk'], wall: WallPlace('架子', Word.on, art: 'box/w_shelf', box: (52, 53, 88, 38), thing: (96, 44, 30), hit: (62, 20, 68, 58)), sky: Sky.indoor, windows: [(174, 54, 52, 38)]),
  ],
  Palace.grandma: [
    RoomPlan('yard', '門口埕', 'box/bg_grandma_yard', ['coop', 'bamboo_chair', 'water_jar', 'bicycle'], wall: WallPlace('架子', Word.on, art: 'box/w_shelf', box: (256, 121, 88, 38), thing: (300, 112, 30), hit: (266, 88, 68, 58)), sky: Sky.outdoor),
    RoomPlan('hall', '正廳', 'box/bg_grandma_hall', ['rattan_chair', 'altar', 'eight_table', 'old_cabinet'], wall: WallPlace('時鐘', Word.on, art: 'box/w_clock', box: (69, 61, 54, 54), thing: (96, 50, 30), hit: (62, 26, 68, 58)), sky: Sky.indoor),
    RoomPlan('kitchen', '灶腳', 'box/bg_grandma_kitchen', ['stove', 'cupboard', 'basket', 'stool'], wall: WallPlace('架子', Word.on, art: 'box/w_shelf', box: (246, 75, 88, 38), thing: (290, 66, 30), hit: (256, 42, 68, 58)), sky: Sky.indoor, windows: [(174, 56, 48, 32)]),
    RoomPlan('garden', '菜園', 'box/bg_grandma_garden', ['cabbage', 'scarecrow', 'wheelbarrow', 'well'], wall: WallPlace('樹枝', Word.on, art: 'box/w_branch', box: (48, 58, 120, 50), thing: (110, 64, 30), hit: (76, 40, 68, 58)), sky: Sky.outdoor),
  ],
  Palace.zoo: [
    RoomPlan('gate', '大門', 'balloon/bg_zoo_gate', ['ticket_booth', 'bench', 'balloon_cart', 'flower_bed'], wall: WallPlace('時鐘', Word.on, art: 'balloon/w_clock', box: (303, 115, 54, 54), thing: (330, 104, 30), hit: (296, 80, 68, 58)), sky: Sky.outdoor),
    RoomPlan('bear', '台灣黑熊', 'balloon/bg_zoo_bear', ['tree_hole', 'bear', 'rock', 'honey_pot'], wall: WallPlace('樹枝', Word.on, art: 'balloon/w_branch', box: (200, 66, 120, 50), thing: (262, 72, 30), hit: (228, 48, 68, 58)), sky: Sky.outdoor),
    RoomPlan('giraffe', '長頸鹿', 'balloon/bg_zoo_giraffe', ['tree', 'giraffe', 'feeder', 'hay'], wall: WallPlace('樹枝', Word.on, art: 'balloon/w_branch', box: (268, 64, 120, 50), thing: (330, 70, 30), hit: (296, 46, 68, 58)), sky: Sky.outdoor),
    RoomPlan('penguin', '企鵝館', 'balloon/bg_zoo_penguin', ['igloo', 'penguin', 'ice', 'pool'], wall: WallPlace('架子', Word.on, art: 'balloon/w_shelf', box: (156, 45, 88, 38), thing: (200, 36, 30), hit: (166, 12, 68, 58)), sky: Sky.indoor, windows: [(64, 64, 272, 82)]),
  ],
  Palace.castle: [
    RoomPlan('bridge', '吊橋', 'stitch/bg_castle_bridge', ['flag', 'castle_gate', 'barrel', 'shield'], wall: WallPlace('時鐘', Word.on, art: 'stitch/w_clock', box: (308, 107, 54, 54), thing: (335, 96, 30), hit: (301, 72, 68, 58)), sky: Sky.outdoor),
    RoomPlan('hall', '大廳', 'stitch/bg_castle_hall', ['armor', 'throne', 'long_table', 'candle'], wall: WallPlace('相框', Word.behind, art: 'stitch/w_frame', box: (156, 49, 70, 58), thing: (214, 50, 30), hit: (180, 26, 68, 58), before: true), sky: Sky.indoor),
    RoomPlan('tower', '塔樓', 'stitch/bg_castle_tower', ['telescope', 'royal_bed', 'chest', 'window_plant'], wall: WallPlace('架子', Word.on, art: 'stitch/w_shelf', box: (256, 69, 88, 38), thing: (300, 60, 30), hit: (266, 36, 68, 58)), sky: Sky.indoor, windows: [(174, 46, 52, 68)]),
    RoomPlan('treasure', '寶藏室', 'stitch/bg_castle_treasure', ['coins', 'treasure_chest', 'cushion', 'vase'], wall: WallPlace('相框', Word.behind, art: 'stitch/w_frame', box: (52, 45, 70, 58), thing: (110, 46, 30), hit: (76, 22, 68, 58), before: true), sky: Sky.indoor),
  ],
  Palace.sea: [
    RoomPlan('coral', '珊瑚', 'stitch/bg_sea_coral', ['seaweed', 'coral', 'anemone', 'sea_rock'], wall: WallPlace('大泡泡', Word.inside, art: 'stitch/w_bubble', box: (272, 42, 56, 56), thing: (300, 70, 30), hit: (266, 46, 68, 58), before: true), sky: Sky.sea),
    RoomPlan('ship', '沉船', 'stitch/bg_sea_ship', ['anchor', 'shipwreck', 'barrel_sea', 'ship_wheel'], wall: WallPlace('大泡泡', Word.inside, art: 'stitch/w_bubble', box: (42, 32, 56, 56), thing: (70, 60, 30), hit: (36, 36, 68, 58), before: true), sky: Sky.sea),
    RoomPlan('shells', '貝殼', 'stitch/bg_sea_shells', ['giant_clam', 'sea_turtle', 'conch', 'sand_castle'], wall: WallPlace('大泡泡', Word.inside, art: 'stitch/w_bubble', box: (172, 42, 56, 56), thing: (200, 70, 30), hit: (166, 46, 68, 58), before: true), sky: Sky.sea),
    RoomPlan('treasure', '寶箱', 'stitch/bg_sea_treasure', ['treasure_sea', 'octopus', 'clay_jar', 'sea_arch'], wall: WallPlace('大泡泡', Word.inside, art: 'stitch/w_bubble', box: (272, 36, 56, 56), thing: (300, 64, 30), hit: (266, 40, 68, 58), before: true), sky: Sky.sea),
  ],
  Palace.market: [
    RoomPlan('entrance', '入口', 'balloon/bg_market_entrance', ['lantern_arch', 'claw_machine', 'scooter', 'sign'], wall: WallPlace('燈籠', Word.behind, art: 'balloon/w_lantern', box: (248, 38, 48, 112), thing: (290, 100, 30), hit: (256, 76, 68, 58), before: true), sky: Sky.outdoor),
    RoomPlan('food', '小吃攤', 'balloon/bg_market_food', ['eggcake_stall', 'steamer', 'plastic_stool', 'small_table'], wall: WallPlace('燈籠', Word.behind, art: 'balloon/w_lantern', box: (158, 0, 48, 112), thing: (200, 62, 30), hit: (166, 38, 68, 58), before: true), sky: Sky.outdoor),
    RoomPlan('games', '遊戲攤', 'balloon/bg_market_games', ['fish_pool', 'ring_toss', 'pinball', 'prize_shelf'], wall: WallPlace('燈籠', Word.behind, art: 'balloon/w_lantern', box: (68, 0, 48, 112), thing: (110, 62, 30), hit: (76, 38, 68, 58), before: true), sky: Sky.outdoor),
    RoomPlan('drinks', '飲料攤', 'balloon/bg_market_drinks', ['tea_stand', 'ice_box', 'straw_cup', 'parasol'], wall: WallPlace('燈籠', Word.behind, art: 'balloon/w_lantern', box: (158, 0, 48, 112), thing: (200, 62, 30), hit: (166, 38, 68, 58), before: true), sky: Sky.outdoor),
  ],
};

/// The room kinds a parent can arrange 「我的家」 from, with the furniture each starts with.
const homeRoomKinds = <RoomPlan>[
  RoomPlan('entry', '玄關', 'box/bg_home_entry', ['shoe_cabinet', 'plant', 'stool', 'front_door'], wall: WallPlace('架子', Word.on, art: 'box/w_shelf', box: (52, 53, 88, 38), thing: (96, 44, 30), hit: (62, 20, 68, 58)), sky: Sky.indoor),
  RoomPlan('living', '客廳', 'box/bg_home_living', ['lamp', 'sofa', 'tv_stand', 'bookcase'], wall: WallPlace('時鐘', Word.on, art: 'box/w_clock', box: (273, 51, 54, 54), thing: (300, 40, 30), hit: (266, 16, 68, 58)), sky: Sky.indoor, windows: [(174, 54, 52, 38)]),
  RoomPlan('kitchen', '廚房', 'box/bg_home_kitchen', ['fridge', 'rice_cooker', 'dining_table', 'cupboard'], wall: WallPlace('相框', Word.behind, art: 'box/w_frame', box: (242, 41, 70, 58), thing: (300, 42, 30), hit: (266, 18, 68, 58), before: true), sky: Sky.indoor, windows: [(174, 50, 52, 38)]),
  RoomPlan('bedroom', '臥室', 'box/bg_home_bedroom', ['wardrobe', 'bed', 'toy_box', 'desk'], wall: WallPlace('架子', Word.on, art: 'box/w_shelf', box: (52, 53, 88, 38), thing: (96, 44, 30), hit: (62, 20, 68, 58)), sky: Sky.indoor, windows: [(174, 54, 52, 38)]),
  RoomPlan('bath', '浴室', 'box/bg_home_bath', ['bathtub', 'washer', 'sink', 'laundry_basket'], wall: WallPlace('架子', Word.on, art: 'box/w_shelf', box: (256, 53, 88, 38), thing: (300, 44, 30), hit: (266, 20, 68, 58)), sky: Sky.indoor, windows: [(174, 60, 52, 36)]),
  RoomPlan('balcony', '陽台', 'box/bg_home_balcony', ['washer', 'plant', 'laundry_basket', 'stool'], wall: WallPlace('樹枝', Word.on, art: 'box/w_branch', box: (238, 38, 120, 50), thing: (300, 44, 30), hit: (266, 20, 68, 58)), sky: Sky.indoor, windows: [(34, 40, 332, 110)]),
];

/// The furniture a parent can put in any slot of 「我的家」.
const homeCatalog = <String>['shoe_cabinet', 'stool', 'plant', 'front_door', 'sofa', 'tv_stand', 'lamp', 'bookcase', 'fridge', 'rice_cooker', 'dining_table', 'cupboard', 'bed', 'wardrobe', 'toy_box', 'desk', 'bathtub', 'washer', 'sink', 'laundry_basket', 'altar', 'crib', 'low_table', 'microwave', 'water_dispenser', 'fan', 'book_rack', 'bunk_bed', 'drying_rack', 'fish_tank', 'massage_chair'];
