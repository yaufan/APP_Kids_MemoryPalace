// Written by design/art/rooms.py (python3 build.py rooms): do not edit by hand.
part of 'content.dart';

/// Each palace's rooms, in route order: the room, its background and the furniture in slots 1 to 4.
const palaceRooms = <Palace, List<RoomPlan>>{
  Palace.home: [
    RoomPlan('entry', '玄關', 'box/bg_home_entry', ['shoe_cabinet', 'plant', 'stool', 'front_door']),
    RoomPlan('living', '客廳', 'box/bg_home_living', ['lamp', 'sofa', 'tv_stand', 'bookcase']),
    RoomPlan('kitchen', '廚房', 'box/bg_home_kitchen', ['fridge', 'rice_cooker', 'dining_table', 'cupboard']),
    RoomPlan('bedroom', '臥室', 'box/bg_home_bedroom', ['wardrobe', 'bed', 'toy_box', 'desk']),
  ],
  Palace.grandma: [
    RoomPlan('yard', '門口埕', 'box/bg_grandma_yard', ['coop', 'bamboo_chair', 'water_jar', 'bicycle']),
    RoomPlan('hall', '正廳', 'box/bg_grandma_hall', ['rattan_chair', 'altar', 'eight_table', 'old_cabinet']),
    RoomPlan('kitchen', '灶腳', 'box/bg_grandma_kitchen', ['stove', 'cupboard', 'basket', 'stool']),
    RoomPlan('garden', '菜園', 'box/bg_grandma_garden', ['cabbage', 'scarecrow', 'wheelbarrow', 'well']),
  ],
  Palace.zoo: [
    RoomPlan('gate', '大門', 'balloon/bg_zoo_gate', ['ticket_booth', 'bench', 'balloon_cart', 'flower_bed']),
    RoomPlan('bear', '台灣黑熊', 'balloon/bg_zoo_bear', ['tree_hole', 'bear', 'rock', 'honey_pot']),
    RoomPlan('giraffe', '長頸鹿', 'balloon/bg_zoo_giraffe', ['tree', 'giraffe', 'feeder', 'hay']),
    RoomPlan('penguin', '企鵝館', 'balloon/bg_zoo_penguin', ['igloo', 'penguin', 'ice', 'pool']),
  ],
  Palace.castle: [
    RoomPlan('bridge', '吊橋', 'stitch/bg_castle_bridge', ['flag', 'castle_gate', 'barrel', 'shield']),
    RoomPlan('hall', '大廳', 'stitch/bg_castle_hall', ['armor', 'throne', 'long_table', 'candle']),
    RoomPlan('tower', '塔樓', 'stitch/bg_castle_tower', ['telescope', 'royal_bed', 'chest', 'window_plant']),
    RoomPlan('treasure', '寶藏室', 'stitch/bg_castle_treasure', ['coins', 'treasure_chest', 'cushion', 'vase']),
  ],
  Palace.sea: [
    RoomPlan('coral', '珊瑚', 'stitch/bg_sea_coral', ['seaweed', 'coral', 'anemone', 'sea_rock']),
    RoomPlan('ship', '沉船', 'stitch/bg_sea_ship', ['anchor', 'shipwreck', 'barrel_sea', 'ship_wheel']),
    RoomPlan('shells', '貝殼', 'stitch/bg_sea_shells', ['giant_clam', 'sea_turtle', 'conch', 'sand_castle']),
    RoomPlan('treasure', '寶箱', 'stitch/bg_sea_treasure', ['treasure_sea', 'octopus', 'clay_jar', 'sea_arch']),
  ],
  Palace.market: [
    RoomPlan('entrance', '入口', 'balloon/bg_market_entrance', ['lantern_arch', 'claw_machine', 'scooter', 'sign']),
    RoomPlan('food', '小吃攤', 'balloon/bg_market_food', ['eggcake_stall', 'steamer', 'plastic_stool', 'small_table']),
    RoomPlan('games', '遊戲攤', 'balloon/bg_market_games', ['fish_pool', 'ring_toss', 'pinball', 'prize_shelf']),
    RoomPlan('drinks', '飲料攤', 'balloon/bg_market_drinks', ['tea_stand', 'ice_box', 'straw_cup', 'parasol']),
  ],
};

/// The room kinds a parent can arrange 「我的家」 from, with the furniture each starts with.
const homeRoomKinds = <RoomPlan>[
  RoomPlan('entry', '玄關', 'box/bg_home_entry', ['shoe_cabinet', 'plant', 'stool', 'front_door']),
  RoomPlan('living', '客廳', 'box/bg_home_living', ['lamp', 'sofa', 'tv_stand', 'bookcase']),
  RoomPlan('kitchen', '廚房', 'box/bg_home_kitchen', ['fridge', 'rice_cooker', 'dining_table', 'cupboard']),
  RoomPlan('bedroom', '臥室', 'box/bg_home_bedroom', ['wardrobe', 'bed', 'toy_box', 'desk']),
  RoomPlan('bath', '浴室', 'box/bg_home_bath', ['bathtub', 'washer', 'sink', 'laundry_basket']),
  RoomPlan('balcony', '陽台', 'box/bg_home_balcony', ['washer', 'plant', 'laundry_basket', 'stool']),
];

/// The furniture a parent can put in any slot of 「我的家」.
const homeCatalog = <String>['shoe_cabinet', 'stool', 'plant', 'front_door', 'sofa', 'tv_stand', 'lamp', 'bookcase', 'fridge', 'rice_cooker', 'dining_table', 'cupboard', 'bed', 'wardrobe', 'toy_box', 'desk', 'bathtub', 'washer', 'sink', 'laundry_basket', 'altar'];
