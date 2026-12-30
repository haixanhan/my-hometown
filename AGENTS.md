# Project Context

Start with [project status and next actions](docs/MASTER_STATUS.md).

The project is configured for Godot 4.7 in `project.godot` and uses GDScript.
The street expansion was smoke-tested with Godot 4.7.2 stable.

The game is a 2D top-down pixel-art life RPG set in modern Vietnam.
The player explores a Vietnamese neighborhood and completes ordinary-life
quests for local residents.

## Current state

The playable prototype currently includes:

- A Vietnamese-themed main menu
- 640x360 pixel-style gameplay with integer window scaling
- Player movement and 4-direction animations
- A follow camera limited to the combined outdoor world bounds
- Nine connected outdoor Regions, with thirteen crossings in one coordinate
  system, one camera, and a shared outdoor perimeter
- Versioned world data and a tool that generates and verifies chunk data
  for the current outdoor map
- Runtime terrain streaming with collision checks and an F3 debug overlay
- NPC and street-life streaming by distance, with session state across
  the outdoor seam
- Daily NPC schedules, shop hours, and weather-dependent street activity
- A seven-day calendar, sprinting and food, neighbor gifts, repeatable work,
  a home storage and furnishing upgrade, Chợ phiên, and Đêm Trung thu
- A persistent quest cat and weather
- A minimap and interactive world map with quest markers and saved waypoints
- Enterable player house and Cô Hoa's grocery with their own camera bounds
- Map boundaries and tile collision
- NPC interaction prompts and keyboard controls
- Animated, typewritten, multi-line dialogue
- The `QuestManager`, `InventoryManager`, `WalletManager`, and `SaveManager`
  autoloads
- Separate `Music` and `SFX` audio buses with persistent menu volume sliders
- Optional background music, street ambience, footsteps, and purchase sound
- A bread-delivery quest with item and cash rewards
- A lost-cat quest with following and return behavior
- Bà Sáu's fish-sauce errand with an advance, shop purchase, and cash reward
- Cô Hoa's grocery shop with four purchasable items and a friendship discount
- Main story "Một Góc Phố Nhỏ": 4 chapters, 12 story quests (`story_01`–`story_12`), reuses core quests and Q01–Q15, tracked via `quests.main_story` in save v3
- A five-slot hotbar and a 14-slot bag at home
- A quest HUD and wallet HUD
- An in-game clock with lighting that changes over the day
- Version-3 JSON saves for player progress, weather, and NPC state
- Vietnamese character and tile palettes
- A separate neighborhood visual test scene

The project entry scene is `res://MainMenu.tscn`. The Vietnamese main menu
offers new game, continue, settings, and quit. Settings contains 0-100% music
and SFX sliders. Gameplay runs in
`res://scenes/neighborhood_gameplay.tscn`; `main.tscn` and
`scenes/vietnam_neighborhood_test.tscn` are legacy/test scenes.

## Main gameplay scene

The persistent gameplay scene is `scenes/neighborhood_gameplay.tscn`.
`AreaManager` opens the compiled world index. Its child `ChunkStreamer`
loads the starting view and the collision around a following quest cat,
then queues nearby terrain on the shared TileMapLayers. Its child
`NpcStreamer` activates or suspends NPCs by distance and restores streamed
vendors by stable ID. It reads local walking routes and work and rest times
from `data/world/daily_routines.json`. See [Living World](docs/gameplay/LIVING_WORLD.md).
`data/world/world.json` declares Region
origins, the outdoor crossings, and streaming settings. `scripts/outdoor_layout.gd`
handles coordinate lookup, world bounds, chunk addresses, and perimeter walls.
World data schema v1 and the generated chunk format are documented in
[`docs/technical/WORLD_DATA_FORMAT.md`](docs/technical/WORLD_DATA_FORMAT.md).

Important nodes:

- `AreaManager`: child of the gameplay root, not an autoload
- `AreaManager/Interiors`: mounts room scenes and coordinates door transitions
- `UI/ScreenUI/WorldMap`: outdoor map overlay, including when opened from an interior
- `Player/Camera2D`: persistent camera with outdoor and per-room bounds
- `LostCat`: single quest cat shared across all Regions
- `Environment/Ground`, `Environment/Roads`, `Environment/Buildings`,
  `Environment/Foreground`: tile map layers
- `Props`: y-sorted props
- `WorldClock` and `WorldLighting`: in-game clock and world tint
- `Player`: player character
- `NPC_CoLan`: bread quest giver
- `NPC_KhachHang`: bread delivery target
- `NPC_BacTu`: lost-cat quest giver
- `NPC_BaSau`: fish-sauce quest giver
- `NPC_CoHoa`: grocery shop. Press `E` at the counter to buy or ask when it opens.
- `NPC_CoMai`, `NPC_ChuBay`, `NPC_CoHanh`: streamed vendor instances
  described in `data/areas/cho.json`
- `LostCat`: followable lost-cat entity
- `Boundaries`: physical map boundaries
- `SpawnPoints`: player and NPC spawn markers
- `UI/ScreenUI`: gameplay HUD and inventory UI
- `UI/ScreenUI/QuestHUD`: active/completed quest display
- `UI/ScreenUI/WalletHUD`: current money balance
- `UI/ScreenUI/TimeHUD`: in-game time
- `UI/ScreenUI/InventoryWindow`: inventory overlay
- `UI/ScreenUI/ShopWindow`: grocery shop overlay; `Esc` closes it
- `UI/ScreenUI/DialogueBox`: dialogue panel
- `UI/InteractionManager`: interaction prompt and gameplay input lock

Active and cached area NPCs are direct children of the gameplay root so existing relative paths
such as `../UI` and `../UI/InteractionManager` keep working. `LostCat` also
expects `../NPC_BacTu` and `../UI`. Do not reparent these nodes or invent
paths: inspect `scenes/neighborhood_gameplay.tscn` and the relevant script
before changing node references.

## Core systems

### Autoloads

Configured in `project.godot`:

- `QuestManager` -> `scripts/quest_manager.gd` (configured by script UID)
- `InventoryManager` -> `scripts/inventory_manager.gd`
- `WalletManager` -> `scripts/wallet_manager.gd`
- `SaveManager` -> `scripts/save_manager.gd`
- `AudioManager` -> `scripts/audio_manager.gd`

### QuestManager

`QuestManager` owns quest progress and transitions. It loads the three core
definitions from `data/quests/core.json` through `scripts/quest_catalog.gd`.
Q01–Q15 use the separate `QuestSlice` state owned by the same autoload.

- `NOT_STARTED`
- `ACTIVE`
- `READY_TO_COMPLETE`
- `COMPLETED`

Core quests:

- `deliver_bread`: Cô Lan starts the quest and gives 1 `banh_mi`; deliver it
  to `NPC_KhachHang`, then return to Cô Lan for 20,000 VND. It uses quest
  statuses but has no `progress_order`.
- `find_lost_cat`: Bác Tư starts the quest. The cat runs along the paths
  of Công viên and evades the player. Close the gap and press **E** to
  advance `not_found -> following`. Bringing the cat back advances
  `following -> returned`. Talk to Bác Tư for 15,000 VND and 5 reputation.
- `buy_fish_sauce`: Bà Sáu gives a 25,000 VND advance when the quest starts.
  Buy `nuoc_mam` from Cô Hoa, then talk to Bà Sáu to deliver it for 10,000
  VND. Progress is `need_fish_sauce -> has_fish_sauce -> returned`; existing
  `nuoc_mam` also satisfies the item objective.

Quest statuses are `NOT_STARTED`, `ACTIVE`, `READY_TO_COMPLETE`, and
`COMPLETED`. For quests with `progress_order`, use
`QuestManager.set_objective_progress()` so progress advances one step at a
time. NPC scripts must read/write state through `QuestManager`, not duplicate
quest state.

### Inventory and wallet

- `InventoryManager` owns the five carried slots, 14 home slots and separate
  quest items. Both `can_add_item()` and `add_item()` enforce carried capacity.
  Check capacity before spending money. Quest items use the database flag
  `quest_item` and do not need a free slot.
- Cô Lan checks inventory capacity before starting the bread quest and issuing the bread.
- `ItemDatabase` maps item IDs to display names, descriptions, stack sizes,
  icon paths, and shop prices. Keep each price only in this database.
- Cô Hoa sells trà đá (3,000 VND), nước mía (10,000 VND), nước mắm
  (25,000 VND), and bánh bao (8,000 VND). Cô Hoa applies a 20% drink
  discount at 3 affinity. Successful purchases update inventory and wallet
  through their managers and trigger an immediate save.
- The counter opens 07:00–12:00 and 13:30–18:00 in game time. Outside
  those hours, Cô Hoa can sell one bottle of nước mắm when Bà Sáu's quest
  needs it and the player has none.
- While `buy_fish_sauce` is active and the player has no `nuoc_mam`, the shop
  preserves Bà Sáu's 25,000 VND advance when buying other items.
- Buying is rejected without spending money when the wallet is short or the
  inventory has no free stack slot.
- `WalletManager` stores the player balance and formats VND with dots.
- The home bag opens with `I`, gamepad `Y` or the cabinet inside `player_house`.
  Drag to move, swap or merge. Right-click splits a stack. Saved slot order
  survives Continue. Save v3 accepts old inventories and cabinet contents.
- Use **1–5** to use carried items directly and **Shift** to sprint.
  Bà Sáu awards one reusable daily delivery ticket on completing the fish-sauce
  quest. Each outdoor region has one rest bench with a shared daily limit.
  Run `tests/errands_smoke.gd` in an isolated profile as in the life RPG guide.
  Use **L** for the life journal, job guidance, and gifts to a nearby
  neighbor. [Life RPG systems](docs/gameplay/LIFE_RPG.md)
- Gamepad shortcuts open the quest journal (`LB`), exploration notebook
  (`RB`), life journal (`R3`), and world map (`Back`). Press `A` to interact
  or confirm. In the map, choose **Đặt mốc** to aim with directional input.

### Audio

- During gameplay, the gear icon, `Esc` or gamepad `Start` opens the
  music and SFX sliders. The home icon asks to save and return to the main menu.
- `audio/default_bus_layout.tres` defines `Master`, `Music`, and `SFX`; the
  project loads it through `project.godot`.
- `AudioManager` plays background music on `Music`. The street bed, rain,
  market, evening insects, and riverside loops play during gameplay on
  `SFX`, along with footsteps and purchase sounds. The mix fades with
  Region, time, rain, and indoor transitions.
- The menu sliders apply bus volume immediately and save linear volume values
  to `user://settings.cfg` using `ConfigFile`, separate from `savegame.json`.
  Defaults are 80% music and 100% SFX.
- Audio files are optional. Missing files are skipped without load errors;
  the manager prints an informational message.
- Original generated Ogg Vorbis audio is included at:
  - `assets/audio/music/neighborhood_theme.ogg` — 16-second looping background
    music.
  - `assets/audio/sfx/vietnam_street_ambience.ogg` — 12-second looping street
    ambience.
  - `assets/audio/sfx/footstep.ogg` — 0.24-second footstep effect.
  - `assets/audio/sfx/purchase.ogg` — 0.9-second successful-purchase effect.
- The four original `assets/audio/sfx/outdoor_*.wav` loops are generated
  with the market visitors' atlas by `tools/generate_atmosphere_assets.py`.

### Save system

- `SaveManager` writes v3 to `user://savegame.json`. It stores an outdoor
  world ID, world coordinates for the player and cat, facing, inventory,
  wallet, quest progress, hotbar slot, time, weather, and saved NPC state by ID.
- An interior save adds the room ID, room-local actor coordinates, and
  outdoor return facing. The world coordinates remain available for
  returning outdoors and for recovery if the room is unavailable.
- The optional `world_map` field stores discovered Region IDs, the waypoint
  in outdoor world coordinates, and the minimap preference.
- The optional `life` field stores the day, energy, affinity, storage,
  furnishings, work progress and event claims.
- Continue migrates v1 and v2 in memory. V1 uses `neighborhood` for player
  and cat. V2 uses each actor's own Region offsets. A blocked position is
  moved to the closest valid tile center in its Region. The input and
  autosave locks are released after spawn terrain and collision are ready.
- The writer verifies a temporary file before replacing the main save.
  `savegame.json.bak` holds the previous valid save. When the primary is
  missing or invalid, Continue can read that backup. The first successful
  migration from each legacy version preserves the original bytes in
  `savegame.json.v1.bak` or `savegame.json.v2.bak`.
- The player starts at the neighborhood's main entrance. The quest cat
  starts at the `LostCatSpawn` marker in Công viên and uses the ordered
  `LostCatPath` markers. The cat keeps its position while asleep offscreen
  and stays active when following the player.
- The game clock starts at 07:00 and advances one in-game minute per real
  second. Saves without `time_minutes` resume at 07:00. Missing newer quest
  entries default to `NOT_STARTED`.
- Time pauses during dialogue, while the inventory is open, and while the shop
  is open. `CanvasModulate` changes world lighting without tinting the HUD.
- Quest updates are saved after the current operation finishes. Successful
  shop purchases save immediately; gameplay saves on unregister and exit.
- Continue is enabled when the primary or an eligible recovery copy is
  valid. Starting a new game asks for confirmation when the slot has a
  primary or recovery file, clears both, and resets quest, inventory, and
  wallet state. The migration archives stay available for manual recovery.
- Exiting from the main menu does not write a save.
- See [save format and migration](docs/technical/SAVE_MIGRATION.md) for field meanings
  and recovery behavior.

### Area data and transitions

- `data/areas/neighborhood.json` defines the current 48x32-tile neighborhood,
  tile placements by layer, spawn markers, default and named entrances,
  boundary settings, and NPC roster/positions. Rectangle placements fill
  repeated areas; later placements overwrite earlier tiles at the same cell.
  Main roads run along rows 7–8 and 20–21. Three junctions at columns 6–7,
  20–21, and 37–38 link them into a continuous network. Curbs and crosswalks
  connect sidewalks and the approaches to houses, alleys, and courtyards.
  The bakery alley winds past a small courtyard beside Cô Hoa's grocery.
  Keep the two road alignments used by `decorations.lanes` clear of solid props.
  The route to the market bends around Tiệm Hoa Đầu Ngõ. Trung tâm bends
  around the bookstore and repair shop before the bus station seam. The
  approach to the parcel stand from the market turns around the grocery.
  The [district routes](docs/world/WORLD_EXPANSION.md#các-đoạn-đường-đổi-hướng)
  show where to test the bends on foot.
- `data/areas/cho.json` defines a 48x28-tile market, ground, roads, market
  stalls/props, vendor roster, marker, entrance, boundaries, and return
  connection. The three vendors (`Cô Mai`, `Chú Bảy`, and `Cô Hạnh`) use
  `scenes/interactables/market_vendor.tscn`; their short Vietnamese dialogue
  is data-configured and does not grant quest rewards.
  The road from the neighborhood meets a T-junction with a northern
  loading area and a southern parking entrance. Curb ramps link the
  crosswalks to the market gate and the pedestrian aisles. The aisles
  lead to clustered produce, dry-goods and seafood stalls.
- `data/world/world.json` defines thirteen paved crossings among the
  neighborhood, market, school, park, town center, bus station, fields,
  outskirts, and riverside. Neighborhood starts at tile (0, 0), and the
  market at tile (48, -3). Their crossing at column 48 covers rows 6–9.
  A pedestrian shortcut leads from Hẻm Hoa Giấy to the town center.
  See [World Expansion](docs/world/WORLD_EXPANSION.md) for the new districts.
- `AreaMapBuilder` validates each local map and appends its placements at
  the Region's tile origin. The combined camera bounds run from
  (-1088, -896) to (3072, 1856) pixels. `AreaManager` builds the perimeter and checks that
  each open seam cell is paved and clear for the player.
- Crossing a Region boundary updates the minimap title. Terrain and
  entities stream based on the camera and world positions. Weather reads
  one merged list of world anchors. Scooter and ambient-pet routes keep
  their world coordinates across chunks.
- Outdoor Ground, Roads and Buildings draw below actors even at negative
  world Y. Keep Foreground at its absolute upper layer. The suburb river,
  walkable bridge and livestock routes are authored by
  `tools/generate_expansion_regions.py`. The livestock atlas is generated
  by `tools/generate_street_life.py`.
- `tools/generate_vietnam_tileset.py` generates the Ground and Objects atlases
  (each 8x8 cells), Market atlas (8x4 cells), Street Details atlas (9x12 cells),
  Shade Trees atlas, expansion atlas, Townscape atlas, palette/map documentation, preview,
  and shared TileSet.
  The map grid is 32x32 pixels. TileSet source IDs are Ground `0`, Objects `1`,
  Market `2`, Street Details `3`, Shade Trees `4`, Block Details `5`,
  Connected Streets `6`, Town Expansion `7`, and Townscape `8`.
  Block Details includes props for frontages and stalls, a gate, and paving.
  Shade tree frames are
  64x64 pixels, with trunk-sized collision and a trunk-aligned Y-sort origin.
  Do not repurpose existing Ground/Objects atlas coordinates.
- The circular minimap and full world map share the compiled terrain texture.
  Both show entrances, quest objectives, and the current waypoint. The
  minimap also shows nearby NPCs by stable ID and the player's bearing.
  The full map shows named Regions, outdoor landmarks including the market gate, and a
  scrollable Region list. Water is blue on both maps.
  [Map controls and data](docs/ui/WORLD_MAP.md)
- Street Details supplies modular houses, market canopies, and four animated
  tiles for laundry, canvas valances, bougainvillea, and fans. Each area can
  declare `decorations.signs` and `decorations.lights`. AreaStreetDetails
  rebuilds the Vietnamese labels and pools up to nine nearby lights.
  Street lamps, porch lights, lanterns and cooking lights fade based on
  the time of day and rain.
- `street_weather.gd` schedules rain in game minutes, adjusts the daylight
  tint and wind-driven tiles, and keeps the active weather across transitions.
  `decorations.leaves` lists pixel positions that emit drifting leaves.
  `decorations.puddles` lists points on paving where standing water gathers
  during rain and dries after it stops. Nearby lights tint the reflections
  and heavy rain adds splashes below the awnings.
- `street_life.gd` uses `decorations.perches`, `pets`, and `lanes` for
  ambient birds, dog and cat routes, and directional scooter traffic.
  Vehicles brake for the player and for scooters ahead. Rain slows traffic
  and reduces new arrivals. Birds depart between 06:00 and 19:00 while
  heavy rain is absent. Ambient pets are separate from the quest cat.
  Regenerate their atlas with
  `python -B tools/generate_street_life.py`.
- Market atlas preview:
  `assets/tilesets/vietnam_neighborhood_market_preview.png` labels each cell
  with `(column,row)`. `assets/tilesets/vietnam_neighborhood_market.png` is
  the runtime source-2 texture. The blank market sign has no baked-in text;
  use a Godot `Label` and a font with Vietnamese diacritic glyph coverage for
  any future sign.
- Collision is authored per tile in
  `assets/tilesets/vietnam_neighborhood_tileset.tres`, not in area JSON.
  Market stalls, scale, coolers, crates, handcart, stacked baskets, counter,
  hook rack, and ice cooler have solid collision; baskets, trays, basins, and
  awnings do not. Keep collision polygons compact around blocking footprints.
- Startup logs `Outdoor world ready.` with Region IDs, active terrain chunks, and world bounds.

### Dialogue and interaction

- `DialogueManager` controls speaker text, typewriter animation, dialogue
  opening/closing, and continuation with `E`. It emits `dialogue_started` and
  `dialogue_closed`.
- `InteractionManager` tracks nearby interactables and supplies the same
  target for the `[E]` prompt and the action. It gives doors priority and
  scores other visible targets by distance, facing, and active quest
  relevance. A physics ray excludes targets behind solid walls. The manager
  hides the prompt during dialogue and respects the shared gameplay lock.
- `QuestManager.quest_updated` drives the quest HUD and deferred quest saves;
  objective changes use the same signal with status `ACTIVE`.
- `InventoryManager.item_added`, `item_removed`, and `inventory_changed`
  refresh inventory UI. `WalletManager.balance_changed` refreshes wallet
  displays and the shop's displayed balance.
- `InteractionManager` connects to `dialogue_started`/`dialogue_closed` to
  hide and restore its prompt. `InventoryUI` listens to those dialogue signals
  and to inventory/wallet signals. `LostCat` listens to `dialogue_closed`
  before advancing its objective to `following`.
- NPC `Area2D` body-entered/exited signals register and unregister nearby
  interactables. A pixel speech bubble with blinking dots appears over the
  selected NPC and hides during dialogue or while a modal locks input.
  Interaction trigger circles are hidden while the overlap checks remain
  active. Bác Tư also monitors `ReturnArea` for the player and `LostCat`.
  The outdoor Region is determined from the player's world position.
- `SaveManager` listens to `QuestManager.quest_updated` and defers the save
  until the current quest operation completes.
- When adding signal connections, check `is_connected()` before connecting
  and respect gameplay input locks.
- Preserve existing Vietnamese dialogue and names.

## Main Story

Main story "Một Góc Phố Nhỏ" is a four-chapter campaign with 12 story quests
(`story_01`–`story_12`), reusing the three core quests and Q01–Q15. It is
tracked through `quests.main_story` in save v3.

- `data/quests/main_story.json` contains chapters, points, and quest stages.
- `scripts/main_story_state.gd` owns chapter/progress state (save schema v5),
  validates and restores story data across save versions v1–v5.
- `scripts/main_story_activity.gd` wires UI, dialogue, clock, weather, and
  in-world entities together; renders journal entries, station layouts,
  tray orders, Ô ăn quan minigame, and festival scenes.
- `scripts/main_story_point.gd` handles interactive story points on the map
  (Tuấn, shared yard, market stalls, festival grounds, etc.).
- Quest statuses are `NOT_STARTED`, `ACTIVE`, `READY_TO_COMPLETE`, `COMPLETED`.
- Legacy core quests (`deliver_bread`, `find_lost_cat`, `buy_fish_sauce`) are
  embedded as story stages via `legacy` fields and gated on their completion.
- Smoke tests: `tests/main_story_smoke.gd`, `tests/story_walk.gd`.

See [Quest Roadmap](docs/quests/QUEST_ROADMAP.md) for milestones, dependencies, and
play rules.

## Scene and script layout

- `player.gd`: player movement and sprite animation
- `npc_khach_hang.gd`: customer dialogue and bread delivery
- `quest_hud.gd`: quest title/objective presentation
- `scripts/neighborhood_gameplay.gd`: initializes the persistent gameplay
  scene and registers it with SaveManager
- `scripts/area_manager.gd`: assembles the outdoor world, positions NPCs and
  markers, applies world camera limits, and validates walkable save positions
- `scripts/interior_manager.gd` and `scripts/interior_room.gd`: door input,
  room scenes and collision, camera switching, and outdoor return positions
- `scripts/outdoor_layout.gd`: Region offsets, seams, world bounds, and
  perimeter geometry
- `scripts/area_map_builder.gd`: validates area JSON and builds map layers
- `scripts/market_vendor.gd`: data-configured market vendor interactions
- `scripts/npc_co_lan.gd`: Cô Lan and the bread quest
- `scripts/npc_bac_tu.gd`: Bác Tư and lost-cat return detection
- `scripts/npc_ba_sau.gd`: Bà Sáu and the fish-sauce errand
- `scripts/npc_co_hoa.gd`: Cô Hoa's shop interaction
- `scripts/market_vendor.gd`: data-configured market vendor dialogue
- `scripts/lost_cat.gd`: lost-cat interaction, following, and recovery
- `scripts/main_story_state.gd`: owns chapter/progress state (save schema v5),
  validates and restores story data across save versions v1–v5.
- `scripts/main_story_activity.gd`: wires UI, dialogue, clock, weather, and
  in-world entities together; renders journal entries, station layouts,
  tray orders, Ô ăn quan minigame, and festival scenes.
- `scripts/main_story_point.gd`: handles interactive story points on the map.
- `scripts/dialogue_manager.gd`: dialogue UI and typewriter behavior
- `scripts/interaction_manager.gd`: nearby-NPC prompt and input locking
- `scripts/quest_manager.gd`: quest state
- `scripts/inventory_manager.gd`: inventory state
- `scripts/item_database.gd`: item definitions
- `scripts/wallet_manager.gd`: wallet state
- `scripts/save_manager.gd`: versioned save/load and exit/quest autosave
- `scripts/save_format.gd`: save validation and legacy coordinate migration
- `scripts/world_map_data.gd`: shared chart, landmarks, exploration, and objective positions
- `scripts/ui/world_map.gd` and `scripts/ui/world_map_canvas.gd`: map overlay, projection, and controls
- `scripts/world_clock.gd`: in-game clock, minute change signal, time HUD, and day lighting
- `scripts/daily_routines.gd`: loads shop hours and daily NPC schedules
- `scripts/ui/inventory_ui.gd`: hotbar and inventory window
- `scripts/ui/shop_ui.gd`: grocery shop and purchase handling
- `scripts/ui/inventory_slot.gd`: reusable inventory slot
- `scripts/ui/wallet_hud.gd`: wallet display
- `scripts/main_menu.gd`: menu actions
- `scripts/audio_manager.gd`: audio buses, optional playback, and audio settings
- `scripts/vietnam_neighborhood_test.gd`: legacy map visual test builder

## Technical rules

- Use APIs compatible with configured Godot 4.7. Gameplay checks use Godot 4.7.2.
- Use GDScript with static typing where practical.
- Avoid deprecated Godot 3 or earlier APIs.
- Declare typed arrays explicitly, for example `Array[String]`.
- Use tabs for GDScript indentation.
- Keep scripts modular and reasonably small.
- Do not replace working systems without explaining why.
- Preserve existing Vietnamese dialogue and UI terminology.
- Never invent node paths; inspect the relevant `.tscn` file first.
- Prefer scripts for logic and the Godot Editor for visual placement.
- Do not modify `.tscn` manually unless necessary.
- Check whether a signal is already connected before connecting it.
- Reuse existing autoload managers rather than creating parallel state.
- Use groups for broadly discoverable entities when appropriate:
  `player`, `lost_cat`, `npc`, and `quest_interactable`.
- Do not add paid plugins or external dependencies.
- Keep `.godot/`, build output, and editor caches out of source control.

## Assets

Prefer `$nb3-pixel-character-craft` for pixel art, sprite sheets, NPCs,
characters, pets and 2D animation. Follow [the local guide](docs/PIXEL_CHARACTER_SKILL.md)
and the existing Godot frame conventions. Use local tools by default.
Ask before sending images to an external service or spending API credits.

- Gameplay character sprites and frame resources are in
  `assets/characters/cast/`. Run `python -B tools/generate_neighborhood_cast.py`
  to regenerate them. Each NPC has a separate work animation.
  `npc_performance.gd` plays work, rest, and walking poses, draws pixel-art
  umbrellas, and turns NPCs toward the player during dialogue or purchases.
- `tools/generate_life_items.py` draws the 24×24 icons for bánh mì,
  phần bánh giao, nước mắm, trà đá, nước mía, bánh bao, and bánh Trung thu.
  `scripts/item_database.gd` maps existing item IDs to the generated PNGs.
- `tools/generate_town_details.py` draws the directional atlas for
  bicycles, cyclos, cars and street vendors, plus the wall-notice papers.
  Regenerate the room backdrops with `tools/generate_interiors.py`.
- Character palette: `docs/graphics/character_palette.md`
- Market vendors share a scene and use distinct sprites selected by their
  area NPC IDs.
- Ground and object atlases: `assets/tilesets/`
- Market props atlas: `assets/tilesets/vietnam_neighborhood_market.png`
- Numbered market atlas preview:
  `assets/tilesets/vietnam_neighborhood_market_preview.png`
- Shared tileset resource: `assets/tilesets/vietnam_neighborhood_tileset.tres`
- Tileset atlas documentation: `docs/graphics/vietnam_neighborhood_atlas_map.md`
- UI theme: `ui/themes/main_theme.tres`
- Main menu backdrop: `assets/ui/menu_neighborhood.png`, a native-resolution
  frame captured from the playable neighborhood with the HUD hidden.
- Original UI source assets: `assets/ui/source/`

Sprite and tile generators are in `tools/`. Prefer updating generators and
palette documentation when changing generated art, unless the task explicitly
requires direct scene or resource editing.

## Workflow

Before editing:

1. Inspect the relevant `.tscn`, script, and resource files.
2. Explain the current behavior.
3. List the files that need modification.
4. Propose a small implementation plan.
5. Wait for approval before applying broad architectural changes.

After editing:

1. Summarize changed files.
2. Explain how to test in Godot.
3. List expected `Output` logs.
4. Mention any manual editor steps.

## Phase 1 verification

The Phase 1 smoke suite passes on Godot 4.7.2 with terrain and entity streaming enabled.
The neighborhood and market share one gameplay scene, camera, and coordinate system.

Open the project in Godot 4.7.2 and run the main scene. In gameplay, follow
the eastbound main road through the two sidewalks at the market seam, then
walk back. The HUD title changes and the player, camera, ambient actors,
and quest cat should continue moving without interruption. The lower road's
east edge remains closed.

`tests/phase1_smoke.gd` checks real input across the seam, all three quests,
the shop, weather, the radar, and v1/v2 save fixtures. It refuses to run
against ordinary user data. On Windows PowerShell, point both environment
variables at a new temporary directory whose name begins with `phase1-test-`.

```powershell
$phaseOneRoot = Join-Path ([System.IO.Path]::GetTempPath()) ('phase1-test-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $phaseOneRoot | Out-Null
$env:APPDATA = $phaseOneRoot
$env:MYHOMETOWN_PHASE1_TEST_ROOT = $phaseOneRoot
godot --headless --path . --script tests/phase1_smoke.gd
```

The expected final line is `Phase 1 smoke complete. Failures: 0`. Warnings
for the intentional unknown-Region and malformed-save fixtures are expected.

In a separate Godot 4.7.2 headless comparison, both builds completed 480
crossings in 624 simulated seconds. The pre-Phase-1 build took 25.5 seconds
of wall time and peaked at 75.6 MiB of Godot static memory and 509 nodes.
Phase 1 took 18.0 seconds, 76.5 MiB and 540 nodes. These figures measure the
headless workload. Windowed rendering FPS, draw calls, and frame spikes
still need a graphical Profiler run on the target device.

## Phase 2 verification

`data/world/world.json` and `data/areas/` are the hand-edited source.
`tools/build_world_chunks.gd` uses the same terrain preparation and TileSet
as gameplay and writes `data/world/chunks/index.json` and the indexed chunk
files. Run it after editing source data. Pass `-- --check` to detect missing
or out-of-date output. The expanded world compiles to fifteen chunks with
32×32 tiles per chunk. The extreme northwest and southwest contain strips of camera padding.

`tests/world_chunks_smoke.gd` compares the generated tiles with gameplay,
including negative coordinates, shared Regions, NPC anchors, and route
references. The command is `godot --headless --path . --script tests/world_chunks_smoke.gd`.

## Phase 3 verification

Run the main scene from Godot 4.7.2, start or continue a game, and press **F3**
in a debug build. The overlay shows the current Region and chunk, queued and
failed chunks, load and unload timings, FPS, physics time, node count,
static memory, draw calls, and weather. The new-game log starts with
`Outdoor world ready.` and lists the Region IDs and bounds.
Walk east along the main road from the neighborhood through the market, continue past world
`x = 2048`, and pause briefly to see the west chunks unload. Walk back to
see them load again. No editor scene setup is required.

`tests/chunk_streaming_smoke.gd` tests horizontal, vertical, and diagonal
chunk crossings, tile and physics body restoration, safe teleport, entity
and minimap continuity, and missing or corrupt chunk files. It uses an
isolated user-data folder. Run in PowerShell from the project directory.

```powershell
$phaseThreeRoot = Join-Path ([System.IO.Path]::GetTempPath()) ('phase3-test-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $phaseThreeRoot | Out-Null
$env:APPDATA = $phaseThreeRoot
$env:MYHOMETOWN_PHASE3_TEST_ROOT = $phaseThreeRoot
godot --headless --path . --script tests/chunk_streaming_smoke.gd
godot --headless --path . --fixed-fps 60 --script tests/chunk_streaming_smoke.gd -- --stress
```

Both commands end with `Phase 3 smoke complete. Failures: 0`. Two warnings
about missing or changed chunks come from the isolated test fixture.
The stress command drives 100 legs along the main road with real movement
input over 655 simulated seconds.

On Godot 4.7.2, the headless patrol took 18.21 seconds of wall time. It
loaded 198 chunks and unloaded 200, including repeated visits. During the
patrol, 4–6 chunks were active. The sampled peak was 543 nodes and
78.51 MiB of Godot static memory, ending at 77.34 MiB. Of 39,399 headless
frame intervals, 72 exceeded 16.67 ms and the longest was 58.64 ms.
Windowed FPS, draw calls, and rendering spikes on the target device remain
to be measured with the graphical Profiler.

## Phase 4 verification

See [NPC and street-life streaming](docs/gameplay/NPC_LIFECYCLE.md) for the distance
bands and session state. Start a new game in Godot 4.7.2 and toggle **F3**
to see the counts of nearby, cached, and distant NPCs, visible animals,
and active versus simulated scooters. Walk to the market, press **E**
near Cô Mai, return to the neighborhood, and visit her again. To check
the quest cat, take Bác Tư's quest, find the cat, and lead it back. No
editor scene setup is required.

Run the isolated lifecycle smoke test from the project directory.

```powershell
$phaseFourRoot = Join-Path ([System.IO.Path]::GetTempPath()) ('phase4-test-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $phaseFourRoot | Out-Null
$env:APPDATA = $phaseFourRoot
$env:MYHOMETOWN_PHASE4_TEST_ROOT = $phaseFourRoot
godot --headless --path . --fixed-fps 60 --script tests/entity_streaming_smoke.gd
```

The expected final line is `Phase 4 smoke complete. Failures: 0`.
The suite covers proximity prompts, dialogue pinning, a vendor's suspended
and restored state, pet route continuity, scooter braking and chunk
crossings, birds, and the same quest cat moving through streamed terrain
and returning through Bác Tư's trigger. Phase 1 covers v1/v2 save fixtures,
the shop, and all three quests.

The 655-second simulated patrol from the Phase 3 commands also passed
with entity streaming enabled on Godot 4.7.2. It took 14.93 seconds wall
time, with a sampled peak of 533 nodes, 2 nearby NPCs, 6 street-life sprites,
and 3 simulated scooters. Static memory went from 78.60 to 77.47 MiB.
Of 39,399 headless frame intervals, 30 exceeded 16.67 ms, with a maximum of
23.75 ms. Windowed frame pacing and draw calls need a graphical Profiler run.

## Phase 5 verification

Run the isolated save test from the project directory with Godot 4.7.2.

```powershell
$phaseFiveRoot = Join-Path ([System.IO.Path]::GetTempPath()) ('phase5-test-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $phaseFiveRoot | Out-Null
$env:APPDATA = $phaseFiveRoot
$env:MYHOMETOWN_PHASE5_TEST_ROOT = $phaseFiveRoot
godot --headless --path . --fixed-fps 60 --script tests/save_v3_smoke.gd
```

The expected final line is `Phase 5 smoke complete. Failures: 0`.
Warnings for malformed data, incompatible saves, and blocked backup
writes come from intentional fixtures. The test opens Continue, checks
exact legacy backup bytes, restores a save across a chunk edge, checks
rain, wind, wetness and an offscreen vendor's state, then tests recovery.
The Phase 1 suite also checks v1 defaults, blocked spawn positions and
the old quest and shop flows with v3 enabled.

For a manual check, quit during rain and choose **Tiếp tục**. The time,
player position, and weather should resume from the save. No changes in
the Godot Editor are required.

## Phase 6 verification

Use **E** at the marked house door south of the main road or at Cô Hoa's
storefront north of it. Use **E** by the exit mat to go back outside.
Inside the shop, walk to Cô Hoa by the counter and press **E** to use the
existing checkout. To test Continue indoors, exit the game while inside.
See [room locations and authoring](docs/world/INTERIORS.md).

```powershell
$phaseSixRoot = Join-Path ([System.IO.Path]::GetTempPath()) ('phase6-test-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $phaseSixRoot | Out-Null
$env:APPDATA = $phaseSixRoot
$env:MYHOMETOWN_PHASE6_TEST_ROOT = $phaseSixRoot
godot --headless --path . --fixed-fps 60 --script tests/interior_smoke.gd
```

The expected final line is `Phase 6 smoke complete. Failures: 0`. Normal
transition logs include `Interior ready: player_house`,
`Interior ready: co_hoa_shop`, and `Returned outdoors: neighborhood`.
The test checks held E, movement lock, camera bounds, furniture collision,
outdoor collision readiness, quest-cat transfers, the existing shop,
and an interior Continue. It also tests an unavailable return chunk and
an unavailable room ID. Phase 1–5 regressions pass with interiors enabled.
The artwork is imported by Godot with nearest filtering. No editor scene
setup is required after import.

The outdoor patrol also passed with the door scenes enabled. It ran for
655 simulated seconds, with 198 chunk loads, 200 unloads, and a sampled
peak of 541 nodes. These checks ran headless. Windowed rendering and
frame pacing remain to be checked in Godot.

## Phase 7 verification

Press **M** or click the circular minimap to open the world map. Scroll
to zoom, drag to pan, and click a point inside a Region to place a
waypoint. **M** and **Esc** close the map. **N** toggles the minimap.
Walking from Khu phố into Chợ khu phố reveals the market. Check **Tiếp tục**
after saving to verify both discovery and the waypoint.

```powershell
$phaseSevenRoot = Join-Path ([System.IO.Path]::GetTempPath()) ('phase7-test-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $phaseSevenRoot | Out-Null
$env:APPDATA = $phaseSevenRoot
$env:MYHOMETOWN_PHASE7_TEST_ROOT = $phaseSevenRoot
godot --headless --path . --fixed-fps 60 --script tests/world_map_smoke.gd
```

The expected final line is `Phase 7 smoke complete. Failures: 0`.
The suite drives keyboard and mouse events, checks a waypoint in a
negative world row and rejection in camera padding, tracks all three quests,
crosses the market seam, opens the map from inside a room, and restores
map state through Continue. Phase 1–6 regression suites also pass.

With the overlay closed, the 655-second simulated outdoor patrol passed
with 198 chunk loads, 200 unloads, and a sampled peak of 542 nodes. Phase 7
input and layout checks ran headless. The final appearance and visible
frame pacing in the game window remain to be checked in Godot.

## Phase 8 verification

Press **F5** in Godot and use **Chơi mới** or **Tiếp tục**. Watch
Khách hàng head east along the sidewalk after 07:08. The NPC
crosses a chunk edge and their bread delivery marker follows. The shop
sign changes at 12:00, 13:30, and 18:00. Press **E** at the counter while
closed to ask for the next opening. After taking Bà Sáu's errand, the
counter can sell the required fish sauce during its break.

```powershell
$phaseEightRoot = Join-Path ([System.IO.Path]::GetTempPath()) ('phase8-test-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $phaseEightRoot | Out-Null
$env:APPDATA = $phaseEightRoot
$env:MYHOMETOWN_PHASE8_TEST_ROOT = $phaseEightRoot
godot --headless --path . --fixed-fps 60 --script tests/living_world_smoke.gd
```

The expected final line is `Phase 8 smoke complete. Failures: 0`. The
suite checks the eight schedules, NPC travel and dialogue across chunks,
quest marker movement, rain shelter and umbrellas, traffic and bird
departures, midnight rollover, shop hours, and Continue during an NPC walk.
The chunk catalog and Phase 1–7 regression suites also pass
on Godot 4.7.2. The 655-second simulated patrol recorded 198 chunk
loads, 200 unloads, and a sampled peak of 544 nodes. Godot reported
a Windows root certificate store error at headless startup. Each suite
completed with exit code 0. The umbrella and sign were checked by state.
Their appearance and frame pacing in the game window remain to be checked.

## Phase 9 verification

The expanded outdoor map has nine Regions, twelve crossings, and a
130×86-tile map texture. The riverside has animated water, native terrain
collision, and a walkable wooden landing. Phase 9 uses the existing scene,
world ID, and save format. [World Expansion](docs/world/WORLD_EXPANSION.md)

Run the main scene with **F5**. Walk west along the main road to the school,
or open the world map with **M**, scroll the Region list, and click a name
to center the view there. The region title changes as you cross and the
map records the new Region on arrival.

```powershell
$phaseNineRoot = Join-Path ([System.IO.Path]::GetTempPath()) ('phase9-test-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $phaseNineRoot | Out-Null
$env:APPDATA = $phaseNineRoot
$env:MYHOMETOWN_PHASE9_TEST_ROOT = $phaseNineRoot
godot --headless --path . --script tools/build_world_chunks.gd -- --check
godot --headless --path . --fixed-fps 60 --script tests/world_expansion_smoke.gd
```

The expected lines are `World chunks verified: 15 chunks for vietnam_town`
and `Phase 9 smoke complete. Failures: 0`. The test walks both ways through
every crossing, checks terrain unloads, opens the scrollable chart, reaches
all seven landmarks, checks water collision, and uses Continue from the
riverside with a waypoint and all nine Regions discovered.

The Godot 4.7.2 headless regressions for Phases 1–9 passed. The Phase 9
seam test settled at 6 active chunks after its final crossing. The
655-second Phase 3 patrol with the expanded map recorded 451 loads,
450 unloads, 6–12 active chunks, 625 peak nodes, and 89.76 MiB peak
Godot static memory. The atlas and composed terrain were inspected from
the generated images. Windowed frame pacing remains to be measured.

## Phase 10 verification

Run the main scene with **F5**. Press **L** for the life journal or walk
southeast from the starting point and press **E** at the job board.
Complete the delivery and collect the wages in the market. At the player
house, use **E** at the bed, storage chest, or furniture point. The job,
housing, and event interactions share the ordinary gameplay input lock.
See [activities and the weekly calendar](docs/gameplay/LIFE_RPG.md).

```powershell
$phaseTenRoot = Join-Path ([System.IO.Path]::GetTempPath()) ('phase10-test-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $phaseTenRoot | Out-Null
$env:APPDATA = $phaseTenRoot
$env:MYHOMETOWN_PHASE10_TEST_ROOT = $phaseTenRoot
godot --headless --path . --fixed-fps 60 --script tests/life_rpg_smoke.gd
```

The expected final line is `Phase 10 smoke complete. Failures: 0`.
The suite plays both jobs, continues halfway through the park job,
uses food and sprinting, checks gift limits and the drink discount,
trades at Chợ phiên, claims a mooncake, uses the house chest and bed,
and restores an upgraded house and the calendar through Continue.

The Godot 4.7.2 headless regressions for Phases 1–10 passed, and the
15-chunk catalog was verified. The 655-second patrol recorded 451
loads, 450 unloads, 6–12 active chunks, 662 peak nodes, and 90.66 MiB
peak Godot static memory. Windowed layout and frame pacing remain to be
checked on the target device.

## Lộ trình hợp nhất thế giới mở và nhiệm vụ

Vertical Slice đã có đủ 15 nhiệm vụ mới ở Khu phố và Chợ. Nhấn **J** để
xem, nhận, trả và theo dõi nhiệm vụ. Nhấn **K** để xem sổ tay mèo và các
mốc đã ghé. Tương tác với nhân vật và đạo cụ bằng **E**. Mốc theo dõi
hiện trên bản đồ lớn **M** và minimap.

`data/quests/vertical_slice.json` giữ nội dung Q01–Q15. `QuestManager`
quản lý tiến độ qua `QuestSlice`. `QuestActivities` nối giao diện, hội thoại,
đồng hồ, thời tiết và vật thể trong cảnh. Save v3 có thêm trường tùy chọn
`quests.vertical_slice`. Lịch sự kiện, lựa chọn và lượt đã nhận thưởng cùng
được lưu trong một snapshot với tiền và vật phẩm. Luồng chuyển đổi v1/v2
tiếp tục dùng `SaveFormat` hiện có.

Q11 tính hạn qua nửa đêm. Q09 có thể làm tiếp sau khi tạnh mưa. Cửa hẻm và
phiên chợ đổi trạng thái trong thế giới. Các mốc, dependency và quy tắc chơi
được ghi trong [lộ trình hợp nhất](docs/quests/QUEST_ROADMAP.md).

```powershell
$questCatalogTestRoot = Join-Path ([System.IO.Path]::GetTempPath()) ('quest-catalog-test-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $questCatalogTestRoot | Out-Null
$env:APPDATA = $questCatalogTestRoot
$env:MYHOMETOWN_QUEST_CATALOG_TEST_ROOT = $questCatalogTestRoot
godot --headless --path . --script tests/quest_catalog_smoke.gd
```

Dòng kết quả dự kiến là `Quest catalog smoke complete. Failures: 0`.

```powershell
$questSliceTestRoot = Join-Path ([System.IO.Path]::GetTempPath()) ('quest-slice-test-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $questSliceTestRoot | Out-Null
$env:APPDATA = $questSliceTestRoot
$env:MYHOMETOWN_QUEST_SLICE_TEST_ROOT = $questSliceTestRoot
godot --headless --path . --fixed-fps 60 --script tests/quest_slice_smoke.gd
```

Dòng kết quả dự kiến là `Quest slice smoke complete. Failures: 0`.

## Đồ họa thế giới và khám phá

[Kế hoạch đồ họa thế giới, bố cục và khám phá](docs/world/WORLD_ART_EXPLORATION_MASTER_PLAN.md)
chia công việc thành năm giai đoạn. Phase 1 cải tạo đường nối Khu phố–Chợ
thành ngã ba có cổng, vỉa hè, vạch sang đường và sân giữ xe. Các tuyến xe
có thể dùng nhiều điểm và đổi sprite theo hướng rẽ. Chỉnh các ô trong
`data/areas/cho.json`, giữ nguyên tọa độ Region, rồi biên dịch lại chunk
và minimap bằng `tools/build_world_chunks.gd`.

Kiểm thử Phase 1 đồ họa dùng `tests/quest_slice_smoke.gd` để đi qua
hai vạch sang đường tới cổng chợ và kiểm tra nhánh Bờ sông hai chiều.
Mốc Q08 dùng cùng tọa độ với cổng trên bản đồ. Minimap chỉ vẽ điểm nối
gần người chơi và vẫn chỉ hướng tới mốc đã đặt ở xa.

Phase 2 bổ sung mặt tiền, cụm sinh hoạt và vật liệu lát ở cả chín khu.
`tools/generate_townscape.py` tạo Source 8. Khi biên dịch chunk,
`scripts/townscape_art.gd` chọn biến thể nền theo tọa độ thế giới và nối
mặt nhựa với lối lát. Bài kiểm thử streaming kiểm tra biến thể sau lần
nạp lại, còn bài kiểm thử nhiệm vụ đi qua sân trà đá và khu ăn uống.

### Kiểm thử Phase 3 đồ họa

Đi từ Hẻm Hoa Giấy qua lối lát về phía nam để đến Trung tâm. Nhấn **E**
ở biển chỉ đường, mở **K**, chọn ghi chép rồi nhấn **Đặt mốc**. Ghé sân
trà đá để dùng ghế nghỉ và mua nước. Các điểm khám phá nằm trong
`data/world/exploration.json`; vị trí tính bằng pixel cục bộ trong Region.
Tiến độ được lưu trong hai trường tùy chọn `life.discovered_places`
và `life.last_outdoor_rest_day`.

```powershell
$explorationTestRoot = Join-Path ([System.IO.Path]::GetTempPath()) ('exploration-test-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $explorationTestRoot | Out-Null
$env:APPDATA = $explorationTestRoot
$env:MYHOMETOWN_EXPLORATION_TEST_ROOT = $explorationTestRoot
godot --headless --path . --fixed-fps 60 --script tests/exploration_smoke.gd
```

Dòng kết quả dự kiến là `Exploration smoke complete. Failures: 0`.
Bài kiểm thử dùng Chơi mới và Tiếp tục để kiểm tra điểm khám phá, lựa
chọn mục tiêu, lối tắt và việc đọc save thiếu hai trường mới.

### Kiểm thử Phase 4 đồ họa

Ghé Chợ vào sáng sớm để gặp khách vãng lai, rồi trở lại khu ăn uống sau
17:00 để xem quán lên đèn. Khi mưa, quan sát mái bạt và nền lát quanh
quán phở ở Khu phố. Đi tiếp sang Bờ sông để nghe âm nền chuyển theo
địa điểm. **F3** hiển thị số đèn, khách và lớp âm.

```powershell
python -B tools/generate_atmosphere_assets.py
godot --headless --editor --path . --import
$atmosphereTestRoot = Join-Path ([System.IO.Path]::GetTempPath()) ('atmosphere-test-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $atmosphereTestRoot | Out-Null
$env:APPDATA = $atmosphereTestRoot
$env:MYHOMETOWN_ATMOSPHERE_TEST_ROOT = $atmosphereTestRoot
godot --headless --path . --fixed-fps 60 --script tests/atmosphere_smoke.gd
```

Dòng kết quả dự kiến là `Atmosphere smoke complete. Failures: 0`.
Bài kiểm thử đối chiếu lịch khách, tuyến đi tránh vật cản, đèn và
phản chiếu, phối âm khi đổi khu hoặc vào nhà, cùng thời tiết sau Tiếp tục.

Thử phần chi tiết bổ sung bằng cách nhìn xe trên đường chính vào ban ngày,
đi dọc vỉa hè để thấy xe đẩy hàng rong và nhìn tờ rơi trên mặt tiền.
Ghé Công viên hoặc Bờ sông sau 19:40 để xem đom đóm, rồi vào nhà khi
trời tối để kiểm tra ánh đèn phủ cả phòng. Bài kiểm thử trên cũng kiểm
tra các chi tiết này cùng icon vật phẩm trong danh mục.

### Kiểm thử Phase 5 đồ họa

Chạy Godot ở 640×360, đọc biển Hẻm Hoa Giấy bằng **E**, mở sổ **K**
rồi đặt mốc. Dùng **M** để đối chiếu ký hiệu và khu vực trên bản đồ
lớn. Dùng **N** để bật hoặc tắt minimap, rồi kiểm tra mũi tên trên
viền khi mốc hoặc mục tiêu nằm ngoài khung nhìn.

`tests/world_map_smoke.gd` kiểm tra HUD, ký hiệu, hướng mốc và thao
tác mở bản đồ. `tests/exploration_smoke.gd` kiểm tra lời nhắc dài
và ghi chép cũ. `tests/world_expansion_smoke.gd` đọc fixture v2 có
nhiệm vụ bánh mì đang chạy, đi hai chiều qua 13 điểm nối, rồi kiểm
tra lại nhiệm vụ, vật phẩm và vùng đã khám phá sau Tiếp tục.

Mười bốn bộ kiểm thử đã đạt. Số đo khung hình trước và sau khi sửa HUD
được ghi trong [kết quả Phase 5 đồ họa](docs/world/WORLD_ART_EXPLORATION_MASTER_PLAN.md#kiểm-thử-ảnh-trong-game-và-số-đo).

## Cốt truyện Một Góc Phố Nhỏ

Trong game, mở **J → Cốt truyện** để xem chương và ghim mục tiêu vào bản đồ
**M**. Ảnh và thư được thêm vào sổ **K**. Tuyến có 12 nhiệm vụ qua bốn chương,
dùng lại ba nhiệm vụ gốc. Cảnh kết mở lại điều khiển để tiếp tục chơi tự do.

`data/quests/main_story.json` chứa mục tiêu, lựa chọn và vị trí.
`scripts/main_story_state.gd` kiểm tra thứ tự mục tiêu và lưu tiến độ trong
trường tùy chọn `quests.main_story` của bản lưu v3. Kiểm tra cả hai nhánh
bằng `tests/main_story_smoke.gd` với `APPDATA` và
`MYHOMETOWN_STORY_TEST_ROOT` trỏ cùng một thư mục thử có tiền tố `story-test-`.

Ở Chương 2, hai lời kể mở ghi chép công thức trong **K**. Quầy thử có ba
phiếu chia xôi và lưu sau mỗi phiếu hoàn thành. Trạng thái truyện phiên bản 2
đọc tiến độ phiên bản 1 ở mốc đã chọn bảng giới thiệu và mốc đã nhận ảnh.

[Kế hoạch và tình trạng nghiệm thu thời lượng](docs/planning/MYHOMETOWN_120_MIN_PLAN.md#8-kết-quả-triển-khai)
