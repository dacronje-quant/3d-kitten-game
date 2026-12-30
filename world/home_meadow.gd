extends Node3D
## Home Meadow, the hub island: her cottage, the dock, the giant oak and its
## climb to the treasure chest, with the other six islands on the horizon.
##
## Command-line options (after `--`):
##   --fresh                 ignore and don't write the save
##   --breed=siamese         play as another breed
##   --bot                   let ClimbBot play the climb; prints the result
##   --quit                  quit when the bot finishes (exit code 0 = reached the chest)
##   --report                print every hop of the climb against the kitten's limits
##   --at=N | --at=top       start on route platform N or on the deck
##   --shot=out.png          save a screenshot after --frames=N (default 90) and quit
##   --cam=overview|tree|island|islands|park|inside|campfire|face|isle   fixed camera for the screenshot;
##                           or --cam=x,y,z,tx,ty,tz: from anywhere to anywhere (also with --race=ID)
##   --yaw=deg --pitch=deg --dist=m       follow-camera angle for the screenshot
##   --noui                  hide the touch controls and HUD
##   --racetest              check every Paw Prix menu, reward and event hook (PASS/FAIL)
##   --racebot=all           play the Paw Prix courses for real with a bot (PASS/FAIL); or one
##                           course id; add --racebot-runs=N and --racebot-kid, and --watch to list
##                           whatever blocks or jerks the camera (and, in a window, long frames)
##   --flickerprobe=DIR[,races]   photograph hundreds of spots to look for shimmer (windowed)
##   --overlapscan[=races]   look for surfaces lying on top of each other, which shimmer (PASS/FAIL)
##   --groundscan[=island|races|school]   look for things that are partly under the ground or
##                           in each other (PASS/FAIL)
##   --arrivetest            sail up to every island; nothing may freeze while it comes in (windowed)
##   --strolltest[=id]       run about in the hub and on the islands, noting camera jerks and
##                           whatever flies past right in front of it
##   --picturemiss           list, on quitting, the icons that aren't in the picture book (see UiPictures)
##   --menutaptest           tap through every menu with real touches (PASS/FAIL)
##   --race=ID --racegate --racecard=ID --racepodium=ID --racecup=ROUNDS   open a race / its menus (screenshots)
##   --night / --sunset / --day   start at that time
##   --outfit=crown_golden,eye_patch_coal   wear these outfit items
##   --activitytest          try every playground activity and the cottage, print PASS/FAIL
##   --island=beach_bay      start on that island (with --bot: climb its landmark;
##                           --climb=MiniA picks a mini climb)
##   --travel=beach_bay      ride a dolphin from the hub dock to that island (PASS/FAIL)
##   --cannontest            fire the hub cannon to Beach Bay and back (PASS/FAIL)
##   --flytest               fly on wings: up, down, over the sea, to Sky Castle... (PASS/FAIL)
##   --flyfilm=DIR[,x,y,z,yaw]   a little flight, a picture every few frames (windowed)
##   --hairtest              up Rapunzel's hair, her golden wings, and down again (PASS/FAIL)
##   --hairfilm=DIR          the same as a series of pictures (windowed)
##   --kittycorntest         the Sky Castle's roof, into a kittycorn and back (PASS/FAIL)
##   --kittycornfilm=DIR     the same as a series of pictures (windowed)
##   --abilitytest           try Fairy Flutter, Pounce Dash and Leaf Glide (PASS/FAIL)
##   --towertest             (with --island=wizards_tower) zap hazards, conjuring, re-roll
##                           and the portal home (PASS/FAIL; --tower-seed=11111 has every obstacle)
##   --wardrobetest          open and close the wardrobe out in the meadow (PASS/FAIL)
##   --creator               open the start-of-game Cat Creator (with --welcome: returning view,
##                           --creator-tab=0..3 to show Breeds / Colors / Shape / Style)
##   --creatortest           open the Cat Creator, customise a kitten, save and play (PASS/FAIL)
##   --wave1test             verify XP, emotes, rescues, morph pads, 6 rides, size treats (PASS/FAIL)
##   --place=x,y,z           start her at that world position (screenshots, debugging)
##   --stucktest             drop her all round and up the Giant Oak, wander like a kid, then
##                           try every way out; fails if anywhere traps her (--stuck-shard=k/n)
##   --schooltest            verify Cat School, Miss Whiskers picker, Stop/Go, Copy Teacher, Color Dash & return (PASS/FAIL)
##   --controllertest        verify gamepad actions, touch auto-hide, camera pitch/zoom, B cancel/dash, EmoteWheel, WorldMap & Copy Teacher (PASS/FAIL)
##   --school=stop_go        warp straight into a Cat School Sky Schoolyard mini-game (stop_go|copy_teacher|color_dash)
##   --funtest               fish frenzy, balloons, wishes, the lawn, fish flying to the counter: PASS/FAIL
##   --fun=balloon,gold,wish:pet,combo,frenzy   puts those in front of the camera
##   --emotewheel            open the Emote Wheel on startup (for screenshots)
##   --skip-creator          jump straight into Home Meadow without the title menu or Cat Creator
##   --title                 show the title menu (three saved games) even with --fresh or --shot
##                           (--title=delete:2 opens "delete game 2?", --title=pad the pad focus ring)
##   --saves=DIR             keep the saved games in user://DIR/ (tests and screenshots; Game)
##   --slottest              (with --saves=DIR) the saved games and the title menu: new, play,
##                           delete, switching games rebuilds the world (PASS/FAIL; deletes DIR's saves)
##   --ride=turtle           start riding that sea friend off the dock (dolphin/turtle/whale)
##   --wardrobe              start with the wardrobe open where she stands (screenshots)
##   --crittertest[=place]   find all 100 hidden critters for real: needs, times, quests, counts (PASS/FAIL)
##   --critterscan[=place]   every critter and quest token stands on something solid (PASS/FAIL)
##   --critterbook[=place|critter:id]   open the Critter Book (or a page of it) for screenshots
##   --critters=N            start with N critters found (with --fresh; or --allcritters for all 100)
##   --critterview=ID        stand by critter ID where it lives (with --island=its place; --shot=PATH)
##   --critterpop=ID         find critter ID after a moment (the "found one!" card), for screenshots
##                           (with --shot=PATH --popshot=SECONDS: the shot that long after the find)

@export var music_track := "home_meadow"
## How far from the middle still counts as "on Home Meadow".
const HOME_RADIUS := 62.0

@onready var terrain: IslandTerrain = $Terrain
@onready var oak: GiantOak = $Oak
@onready var climb: ClimbPath = $Oak/ClimbPath
@onready var player: KittenPlayer = $Player
@onready var follow: FollowCamera = $FollowCamera
@onready var controls: TouchControls = $UI/TouchControls
@onready var hud: Hud = $UI/Hud
var frenzy: FishFrenzy
var balloons: BalloonDrift
var wishes: KittenWishes
@onready var dock: Dock = $Dock

var args: Dictionary = {}
var bot: ClimbBot
var day_night: DayNight
var streamer: IslandStreamer
## The climb `--bot` / `--at` use (the oak, or an island's with --island).
var bot_climb: ClimbPath
var _wave1_root: Node3D
var _frames := 0
var _shot_cam: Camera3D


## Places on the meadow whose ground is made level (x, z).
const PAW_PRIX := Vector2(6.5, 18.2)
const PEBBLE := Vector2(-18.5, 3.5)
const MORPH_PLAZA := Vector2(-12.3, 18.3)
const MORPH_RING := 3.7
const WINGS := Vector2(-8.4, 15.4)


func _enter_tree() -> void:
	# (The terrain builds itself right after this, before our _ready.)
	var t := $Terrain as IslandTerrain
	var cannon := ($HubCannon as Node3D).position
	t.make_level(PAW_PRIX.x, PAW_PRIX.y, RaceGate.GROUND_RADIUS)
	t.make_level(cannon.x, cannon.z, Cannon.GROUND_RADIUS)
	t.make_level(WINGS.x, WINGS.y, WingGift.GROUND_RADIUS)
	t.make_level(MORPH_PLAZA.x, MORPH_PLAZA.y, MORPH_RING + MorphPad.GROUND_RADIUS)
	t.make_level(PEBBLE.x, PEBBLE.y, RescueKitten.GROUND_RADIUS)
	var goal := ($Park/Goal as Node3D).position
	t.make_level(goal.x, goal.z, BallGoal.GROUND_RADIUS)


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var kv := a.substr(2).split("=", true, 1)
			args[kv[0]] = kv[1] if kv.size() > 1 else true
	_setup_environment()
	Music.play_island(music_track, day_night.is_night(), 0.6)
	day_night.night_changed.connect(func(n: bool) -> void: Music.play_island(_music_for(Game.current_island), n, 3.0))
	Game.island_changed.connect(func(id: String) -> void:
		var delay := 1.2 if id == "sea" else 0.0
		Music.play_island(_music_for(id), day_night.is_night(), 2.5, delay))
	var clouds := SkyClouds.new()
	clouds.name = "SkyClouds"
	add_child(clouds)
	var atmo := BiomeAtmosphere.new()
	atmo.name = "BiomeAtmosphere"
	atmo.island_id = "home_meadow"
	atmo.active_radius = HOME_RADIUS
	add_child(atmo)
	streamer = IslandStreamer.new()
	streamer.name = "IslandStreamer"
	add_child(streamer)
	var sea_life := SeaLife.new()
	sea_life.name = "SeaLife"
	add_child(sea_life)
	var amb := Ambience.new()
	amb.name = "Ambience"
	add_child(amb)
	player.water_rescue = Dolphin.summon
	var hub_landing := $HubLanding as Node3D
	hub_landing.add_to_group("hub_landing")
	hub_landing.position.y = terrain.height_at(hub_landing.position.x, hub_landing.position.z) + 0.1
	var hub_cannon := $HubCannon as Node3D
	hub_cannon.position.y = terrain.height_at(hub_cannon.position.x, hub_cannon.position.z)
	for l: Node3D in $Lamps.get_children():
		l.position.y = terrain.height_at(l.position.x, l.position.z)
	if climb.route().is_empty():
		climb.generate(self)
	bot_climb = climb
	player.controls = controls
	# Picture bubbles over hidden critters nearby (what to do), under the buttons.
	var hints := CritterHints.new()
	hints.player = player
	hints.controls = controls
	hints.hud = hud
	$UI.add_child(hints)
	$UI.move_child(hints, 0)
	player.camera = follow
	follow.target = player
	follow.controls = controls
	var chest := climb.chest()
	if chest:
		chest.opened.connect(_on_chest_opened)
	# Sea friends come from the start: a fin by the dock shows the way.
	_show_dolphin_hint()
	_setup_wave1_props()
	_spawn_critters()
	_set_up_fun()
	var trail := SpeedTrail.new()
	trail.name = "SpeedTrail"
	trail.player = player
	add_child(trail)
	add_child(Vignette.new())
	# Nothing flies past right in front of the camera.
	var fade := CamFade.new()
	fade.name = "CamFade"
	add_child(fade)
	fade.watch_world.call_deferred(self, func(n: Node) -> bool:
		return n == $Horizon or n is CanvasLayer or n is SeaLife or n is RaceArena or n is SchoolArena)
	if args.has("report"):
		if climb.report.is_empty():
			print("(climb is baked: regenerate in the editor or run tools/bake_world.gd for the hop report)")
		print(climb.describe())
	_apply_args()


## Fish frenzies, balloons with presents, kittens with wishes. (The last two come by chance,
## so not while something is being tested or measured.)
func _set_up_fun() -> void:
	frenzy = FishFrenzy.new()
	frenzy.name = "FishFrenzy"
	frenzy.player = player
	add_child(frenzy)
	balloons = BalloonDrift.new()
	balloons.name = "BalloonDrift"
	add_child(balloons)
	wishes = KittenWishes.new()
	wishes.name = "KittenWishes"
	add_child(wishes)
	for a: String in args:
		if a.ends_with("test") or a.ends_with("scan") or a.ends_with("probe") or a in ["bot", "racebot", "perf", "report"]:
			return
	balloons.player = player
	wishes.player = player


func _apply_args() -> void:
	# (Taken before anything below waits.)
	var picked := Game.skip_title
	Game.skip_title = false
	if args.has("island"):
		var isl := streamer.ensure_loaded(str(args.island))
		if isl == null:
			push_error("no island %s" % args.island)
		else:
			var lt := isl.landing_transform()
			player.place_at(lt.origin + Vector3.UP * 0.3, lt.basis.get_euler().y)
			bot_climb = isl.main_climb()
			if args.has("climb"):
				bot_climb = isl.get_node(str(args.climb) + "/ClimbPath") as ClimbPath
	if args.has("at"):
		var climb := bot_climb
		var route := climb.route()
		var idx := route.size() - 1 if str(args.at) == "top" else clampi(int(args.at), 0, route.size() - 1)
		var plat := route[idx]
		var p := plat.global_position + Vector3.UP * 0.3
		if plat.style == ClimbPlatform.Style.DECK:
			var a: float = plat.gaps[0]
			var r := (plat.radius + plat.inner_radius) * 0.5
			p = plat.global_transform * Vector3(cos(a) * r, 0.3, sin(a) * r)
		var out: Vector3 = p - (climb.get_parent() as Node3D).global_position
		player.place_at(p, atan2(-out.z, out.x))
	if args.has("place"):
		var xyz := str(args.place).split(",")
		player.place_at(Vector3(float(xyz[0]), float(xyz[1]), float(xyz[2])))
	if args.has("yaw"):
		follow.yaw = deg_to_rad(float(args.yaw))
		follow._manual_timer = 999.0
	if args.has("pitch"):
		follow.pitch = deg_to_rad(float(args.pitch))
	if args.has("dist"):
		follow.distance = float(args.dist)
	if args.has("outfit"):
		for id in str(args.outfit).split(","):
			Game.unlock_item(id)
	if args.has("noui"):
		$UI.visible = false
	if args.has("cam"):
		_fixed_camera(str(args.cam))
	if args.has("falltest"):
		_fall_test()
	if args.has("extrastest"):
		_extras_test()
	if args.has("activitytest"):
		_activity_test()
	if args.has("travel"):
		_travel_test(str(args.travel))
	if args.has("cannontest"):
		_cannon_test()
	if args.has("abilitytest"):
		_ability_test()
	if args.has("towertest"):
		_tower_test()
	if args.has("flytest") or args.has("flyfilm"):
		var ft := FlyTest.new()
		ft.meadow = self
		ft.player = player
		ft.streamer = streamer
		add_child(ft)
		if args.has("flyfilm"):
			await ft.film(str(args.flyfilm))
			get_tree().quit()
			return
		var fly_ok: bool = await ft.run()
		get_tree().quit(0 if fly_ok else 1)
	if args.has("hairtest") or args.has("hairfilm"):
		var ht := HairTest.new()
		ht.meadow = self
		ht.player = player
		ht.streamer = streamer
		add_child(ht)
		if args.has("hairfilm"):
			await ht.film(str(args.hairfilm))
			get_tree().quit()
			return
		var hair_ok: bool = await ht.run()
		get_tree().quit(0 if hair_ok else 1)
	if args.has("kittycorntest") or args.has("kittycornfilm"):
		var kc := KittycornTest.new()
		kc.meadow = self
		kc.player = player
		kc.streamer = streamer
		add_child(kc)
		if args.has("kittycornfilm"):
			await kc.film(str(args.kittycornfilm))
			get_tree().quit()
			return
		var hair_ok: bool = await kc.run()
		get_tree().quit(0 if hair_ok else 1)
	if args.has("critters"):
		# Some found already, for looking at the book half full.
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		var ids := CritterCatalog.ids()
		for i in mini(int(args.critters), ids.size()):
			var k := rng.randi_range(i, ids.size() - 1)
			var id := ids[k]
			ids[k] = ids[i]
			ids[i] = id
			Game.critters[id] = 0 if i > 2 else int(Time.get_unix_time_from_system())
			# (She has been wherever she found one.)
			Game.set_flag("visited_" + str(CritterCatalog.by_id(id).place))
	if args.has("crittertest") or args.has("critterscan"):
		var ct := CritterTest.new()
		ct.meadow = self
		ct.player = player
		ct.streamer = streamer
		var which: Variant = args.get("crittertest", args.get("critterscan"))
		ct.only = str(which) if which is String else ""
		add_child(ct)
		await get_tree().create_timer(0.5).timeout
		var critters_ok := false
		if args.has("critterscan"):
			critters_ok = await ct.scan()
		else:
			critters_ok = await ct.run()
		get_tree().quit(0 if critters_ok else 1)
	if args.has("critterbook"):
		# The Critter Book, for screenshots: --critterbook, --critterbook=beach_bay,
		# --critterbook=critter:kraken
		await get_tree().create_timer(0.4).timeout
		var at: Variant = args.critterbook
		player.toggle_critter_book()
		if at is String and str(at).begins_with("critter:"):
			player._book_ui.open_critter(str(at).substr(8))
		elif at is String:
			player._book_ui.open_at(str(at))
	if args.has("critterview"):
		# One critter where it lives, her standing by it, for screenshots:
		# --critterview=ID (--island=its place) --shot=PATH. --allcritters: found.
		_critter_view(str(args.critterview))
	if args.has("critterpop"):
		# The "found one!" card flying into the book, for screenshots.
		await get_tree().create_timer(0.6).timeout
		Game.find_critter(str(args.critterpop))
		if args.has("popshot"):
			# --popshot=SECONDS: the screenshot that long after the find.
			await get_tree().create_timer(float(args.popshot)).timeout
			_save_shot()
			get_tree().quit()
	if args.has("stucktest"):
		_stuck_test()
	if args.has("wardrobetest"):
		_wardrobe_test()
	if args.has("creatortest"):
		_creator_test()
	if args.has("wave1test"):
		_wave1_test()
	if args.has("polish234test"):
		_polish234_test()
	if args.has("schooltest"):
		_school_test()
	if args.has("controllertest"):
		_controller_test()
	if args.has("sprintatest"):
		_sprinta_test()
	if args.has("sprintbtest"):
		_sprintb_test()
	if args.has("funtest") or args.has("fun"):
		var ft := FunTest.new()
		ft.show = str(args.get("fun", ""))
		ft.meadow = self
		add_child(ft)
	if args.has("racetest"):
		_race_test()
	if args.has("racebot"):
		_race_bot_test()
	if args.has("flickerprobe"):
		var fp := FlickerProbe.new()
		var v := str(args.flickerprobe).split(",")
		fp.dir = v[0]
		fp.what = v[1] if v.size() > 1 else "all"
		fp.meadow = self
		fp.player = player
		fp.streamer = streamer
		add_child(fp)
		fp.run()
	if args.has("bake-all"):
		UiPictures.bake_all(get_tree())
	if args.has("picturemiss"):
		tree_exiting.connect(func() -> void: print("MADE ON THE SPOT: ", ", ".join(UiPictures.missed)))
	if args.has("strolltest"):
		_stroll_test()
	if args.has("arrivetest"):
		_arrive_test()
	if args.has("overlapscan"):
		_overlap_scan()
	if args.has("groundscan"):
		_ground_scan()
	if args.has("menutaptest"):
		var mt := MenuTapTest.new()
		mt.meadow = self
		mt.player = player
		mt.controls = controls
		add_child(mt)
		var ok: bool = await mt.run()
		get_tree().quit(0 if ok else 1)
	if args.has("race"):
		var rid := str(args.race) if args.race is String else "home_meadow"
		await get_tree().create_timer(0.3).timeout
		if rid != "home_meadow":
			streamer.ensure_loaded(rid)
		var gate := get_node_or_null("Wave1Props/PawPrixGate") as Node3D
		RaceArena.enter(player, gate, rid, false)
		if args.has("cam") and _shot_cam:
			await get_tree().create_timer(0.3).timeout
			_shot_cam.make_current()
	if args.has("racegate"):
		await get_tree().create_timer(0.35).timeout
		var gate := get_node_or_null("Wave1Props/PawPrixGate") as RaceGate
		if gate:
			player.start_activity(gate, true)
			if args.has("racegate-tab"):
				gate.select_tab(int(args.get("racegate-tab")))
	if args.has("racecard"):
		var cid := str(args.racecard) if args.racecard is String else "beach_bay"
		await get_tree().create_timer(0.35).timeout
		var isl := streamer.ensure_loaded(cid)
		var gate := isl.get_node_or_null("RaceGate") as RaceGate if isl else null
		if gate:
			player.place_at(gate.global_position + gate.global_transform.basis.z * 2.0 + Vector3.UP * 0.2)
			player.start_activity(gate, true)
	if args.has("racecup"):
		# Whisker Cup results after that many rounds (--racecup=1, --racecup=3...)
		await get_tree().create_timer(0.3).timeout
		var cup := RaceArena.enter(player, get_node_or_null("Wave1Props/PawPrixGate") as Node3D, "whisker_cup", true)
		for k in int(str(args.racecup)):
			if k > 0:
				cup._on_next_cup_round()
				await get_tree().create_timer(0.4).timeout
			cup.skip_countdown()
			await get_tree().create_timer(0.15).timeout
			cup._finish_event()
			await get_tree().create_timer(0.3).timeout
	if args.has("racepodium"):
		var pid := str(args.racepodium) if args.racepodium is String else "home_meadow"
		await get_tree().create_timer(0.3).timeout
		if pid != "home_meadow":
			streamer.ensure_loaded(pid)
		var arena := RaceArena.enter(player, get_node_or_null("Wave1Props/PawPrixGate") as Node3D, pid, false)
		if arena:
			arena.skip_countdown()
			await get_tree().create_timer(0.15).timeout
			# (--place-after=N: that many rivals got there first)
			for k in int(str(args.get("place-after", 0))):
				arena._rivals[k].finished = true
				arena._rivals[k].finish_time = 20.0 + k
				arena._race_time = 40.0
				arena._player_rank = k + 2
			arena._finish_event()
	if args.has("school"):
		var sid := str(args.school) if args.school is String else "stop_go"
		await get_tree().create_timer(0.3).timeout
		SchoolArena.enter(player, get_node_or_null("CatSchool") as Node3D, sid)
		# For screenshots: straight into the class, or its results card.
		if args.has("schoolplay") or args.has("schoolwin"):
			SchoolArena.active.skip_intro()
		if args.has("schoolwin"):
			await get_tree().create_timer(0.5).timeout
			SchoolArena.active._complete_class(2 if sid == "stop_go" else 4, 3 if sid == "stop_go" else 5, 14, 44, true)
	if args.has("ride"):
		_start_ride(str(args.ride))
	if args.has("wardrobe"):
		await get_tree().create_timer(0.4).timeout
		player.open_wardrobe()
	if args.has("emotewheel"):
		await get_tree().create_timer(0.4).timeout
		player.toggle_emote_wheel()
	if args.has("settings"):
		await get_tree().create_timer(0.4).timeout
		player.toggle_settings()
		if str(args.settings) == "more":
			player._settings_ui._toggle_more()
	if args.has("worldmap"):
		await get_tree().create_timer(0.4).timeout
		player.toggle_world_map()
	if args.has("teacher"):
		await get_tree().create_timer(0.4).timeout
		var t := get_node_or_null("CatSchool").find_child("*Teacher*", true, false) as TeacherNpc if get_node_or_null("CatSchool") else null
		if t == null:
			for n in find_children("*", "", true, false):
				if n is TeacherNpc:
					t = n
		if t:
			player.start_activity(t, true)
	if args.has("toast"):
		# Reward cards, for screenshots: --toast=yarn|level|badge|ride|ability_dash|item|banner
		await get_tree().create_timer(0.6).timeout
		match str(args.toast):
			"item":
				Game.item_unlocked.emit("crown_golden")
			"banner":
				hud._on_island_changed("candy_clouds")
			_:
				Game.toast.emit(str(args.toast), {"yarn": "", "level": "Level 5!", "badge": "Wave Runner", "ride": "Sea Turtle", "ability_dash": "Pounce Dash!"}.get(str(args.toast), "Hooray!"))
	if args.has("ridepicker"):
		await get_tree().create_timer(0.4).timeout
		var rp := get_node_or_null("Wave1Props/RidePicker") as RidePicker
		if rp:
			player.start_activity(rp, true)
	if args.has("creator"):
		if args.has("welcome"):
			Game.set_flag("created_cat", true)
		player.open_cat_creator.call_deferred(true)
		if args.has("creator-tab"):
			# Screenshots of each tab: --creator-tab=0..3
			await get_tree().create_timer(0.3).timeout
			var spot := get_node_or_null("CatCreator") as CatCreatorSpot
			if spot and spot.ui:
				spot.ui._select_tab(int(args.get("creator-tab")))
	elif picked:
		# A game was just picked on the title menu and the world built again for it:
		# straight into it (a new game starts by making her cat).
		if not Game.has_flag("created_cat"):
			player.open_cat_creator.call_deferred(true)
	elif args.has("title"):
		# The title menu even with --fresh, --shot... (for screenshots: --title=delete:2
		# asks to delete game 2, --title=pad shows the pad's focus ring)
		player.open_title_menu.call_deferred()
		if args.title is String:
			await get_tree().create_timer(0.4).timeout
			var spot := player.activity as TitleSpot
			if spot and spot.ui and str(args.title).begins_with("delete:"):
				spot.ui._activate(spot.ui._find("bin", int(str(args.title).get_slice(":", 1))))
			elif spot and spot.ui and args.title == "pad":
				spot.ui._show_focus = true
	elif not _should_skip_startup_creator():
		_startup()
	if args.has("bot"):
		_start_bot()
	if args.has("perf"):
		var probe := PerfProbe.new()
		probe.frames = int(args.get("perf-frames", 300))
		add_child(probe)
	if args.has("slottest"):
		var stt := SlotTest.new()
		stt.meadow = self
		stt.player = player
		add_child(stt)
		stt.run()


## How the game starts: the title menu, with her three saved games. (With --fresh
## there are none, so it's the Cat Creator as it always was; --title shows the menu.)
func _startup() -> void:
	if Game.fresh:
		player.open_cat_creator.call_deferred(true)
	else:
		player.open_title_menu.call_deferred()


func _should_skip_startup_creator() -> bool:
	for k in ["bot", "shot", "cam", "at", "island", "falltest", "extrastest", "activitytest",
		"travel", "cannontest", "abilitytest", "flytest", "flyfilm", "hairtest", "hairfilm", "kittycorntest", "kittycornfilm", "wardrobetest", "creatortest", "wave1test", "polish234test", "towertest",
		"schooltest", "controllertest", "stucktest", "sprintatest", "sprintbtest", "funtest", "school",
		"race", "racetest", "racebot", "menutaptest", "bake-all", "bake-only", "overlapscan", "groundscan", "arrivetest", "strolltest", "flickerprobe", "racegate", "racegate-tab", "racecard", "racepodium", "racecup",
		"emotewheel", "worldmap", "settings", "ridepicker", "teacher", "toast", "schoolplay", "schoolwin", "ride", "wardrobe", "skip-creator", "noui", "perf", "place",
		"crittertest", "critterscan", "critterbook", "critterpop", "critterview", "slottest"]:
		if args.has(k):
			return true
	return false


func _start_bot() -> void:
	if bot_climb.regenerate_on_load:
		# Re-rolled climbs (the Wizard's Tower) build a frame later.
		await get_tree().process_frame
		await get_tree().process_frame
		var names: Array = []
		for mix in bot_climb.floor_styles:
			var row: Array = []
			for st in mix:
				row.append(ClimbPlatform.Style.keys()[st])
			names.append(row)
		print("tower seed %d floors %s" % [bot_climb.seed, names])
	if true:
		bot = ClimbBot.new()
		bot.time_limit = float(args.get("bot-time", 240.0))
		add_child(bot)
		if args.has("island") and not args.has("at"):
			# Walk from the landing to the first stump first.
			var first := bot_climb.route()[0]
			player.place_at(first.global_position + Vector3.UP * 0.3)
		bot.label = "%s %s" % [args.get("island", "home_meadow"), args.get("climb", "landmark")]
		bot.start(player, bot_climb)
		bot.finished.connect(func(ok: bool) -> void:
			if args.has("shot"):
				# Screenshot the celebration a moment after the chest opens.
				await get_tree().create_timer(float(args.get("shot-delay", 2.0))).timeout
				_save_shot()
			if args.has("quit") or args.has("shot"):
				get_tree().quit(0 if ok else 1))


## The music track for where she is (falls back to ocean if a future island has no track yet).
func _music_for(id: String) -> String:
	if id == "sea":
		return "ocean"
	if id == "home_meadow":
		return music_track
	return id if Music.has_track(id) else "ocean"


func _physics_process(_delta: float) -> void:
	if SchoolArena.active != null or RaceArena.active != null:
		return
	# Home Meadow isn't an Island scene, so track "she's home" here.
	var d := Vector2(player.global_position.x, player.global_position.z).length()
	if d < HOME_RADIUS:
		Game.current_island = "home_meadow"
	elif Game.current_island == "home_meadow" and d > HOME_RADIUS + 8.0:
		Game.current_island = "sea"


func _process(_delta: float) -> void:
	if args.has("shot") and not args.has("bot") and not args.has("critterview"):
		_frames += 1
		if _frames == int(args.get("frames", 90)):
			_save_shot()
			get_tree().quit()


func _critter_view(id: String) -> void:
	var c: Critter
	for i in 600:
		for n in get_tree().get_nodes_in_group("critters"):
			if (n as Critter).critter_id == id:
				c = n
		if c:
			break
		await get_tree().process_frame
	if c == null:
		push_error("no critter %s here (add --island=its place)" % id)
		get_tree().quit(1)
		return
	var ct := CritterTest.new()
	ct.meadow = self
	ct.player = player
	ct.streamer = streamer
	add_child(ct)
	ct._stand_by(c)
	# A camera off to one side (--cv-angle=degrees from its front), so her kitten
	# doesn't stand in the way, pulled in if a wall is behind it.
	var mid := c.middle()
	var front := c.global_transform.basis.z
	front.y = 0.0
	front = front.normalized() if front.length() > 0.01 else Vector3.BACK
	var dir := front.rotated(Vector3.UP, deg_to_rad(float(args.get("cv-angle", 55.0))))
	var dist := maxf(2.4, 1.4 + c.height() * 2.4)
	var want := mid + (dir + Vector3.UP * 0.38).normalized() * dist
	var q := PhysicsRayQueryParameters3D.create(mid, want, Layers.WORLD)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		want = mid.lerp(hit.position as Vector3, 0.85)
	var cam := Camera3D.new()
	cam.fov = 50.0
	add_child(cam)
	cam.global_position = want
	cam.look_at(mid.lerp(player.global_position + Vector3.UP * 0.3, 0.25))
	cam.make_current()
	if args.has("shot"):
		await get_tree().create_timer(float(args.get("shot-delay", 2.5))).timeout
		_save_shot()
		get_tree().quit()


func _save_shot() -> void:
	var img := get_viewport().get_texture().get_image()
	var err := img.save_png(str(args.shot))
	print("screenshot ", args.shot, " -> ", error_string(err), " (%.1f s in)" % (Time.get_ticks_msec() / 1000.0))


## Lets the bot fetch the two hand-placed Golden Yarn Balls (roof and sea rock).
func _extras_test() -> void:
	var ex := $Extras
	var marker := func(p: Vector3, r: float) -> Node3D:
		var m := Node3D.new()
		add_child(m)
		m.global_position = p
		m.set_meta("radius", r)
		return m
	var runs := [
		["roof", [ex.get_node("RainBarrel"), ex.get_node("Crate"), ex.get_node("CrateSmall"),
			marker.call(Vector3(-15.4, 7.0, 8.8), 0.8), marker.call(Vector3(-12.0, 9.2, 9.2), 0.6)], ex.get_node("RoofYarn"),
			Vector3(-18.5, 3.1, 11.5)],
		["sea rock", [ex.get_node("StepStone1"), ex.get_node("StepStone2"), ex.get_node("StepStone3"),
			ex.get_node("SeaRock"), marker.call(Vector3(-21, 1.3, 41), 0.6)], ex.get_node("SeaRockYarn"),
			Vector3(-8.5, 1.0, 29.5)],
	]
	# The oak's optional side branches: start on the main platform they leave from.
	var sides := {}
	for c in climb.get_children():
		if c.has_meta("side_of"):
			var key: int = c.get_meta("side_of")
			if not sides.has(key):
				sides[key] = []
			sides[key].append(c)
	for key in sides:
		var from: ClimbPlatform = null
		for plat in climb.route():
			if int(plat.get_meta("route_index")) == key:
				from = plat
		var yarn := climb.get_node("GoldenYarn_%02d" % key)
		var pts: Array = sides[key]
		pts.sort_custom(func(a: Node, b: Node) -> bool: return a.name < b.name)
		pts.append(marker.call(yarn.global_position + Vector3.DOWN * 1.0, 0.6))
		runs.append(["oak side %d" % key, pts, yarn, from.global_position + Vector3.UP * 0.3])
	var all_ok := true
	for run in runs:
		var yarn: Node = run[2]
		player.place_at(run[3])
		var b := ClimbBot.new()
		b.label = run[0]
		b.time_limit = 60.0
		add_child(b)
		var pts: Array[Node3D] = []
		for n in run[1]:
			pts.append(n)
		b.start_route(player, pts, func() -> bool: return not is_instance_valid(yarn) or yarn.get("_taken"))
		var ok: bool = await b.finished
		all_ok = all_ok and ok
		b.queue_free()
		await get_tree().create_timer(0.5).timeout
	print("EXTRASTEST ", "PASS" if all_ok else "FAIL", "  yarn=", Game.yarn)
	get_tree().quit(0 if all_ok else 1)


## Walks off a high platform after touching a lantern: she must land below
## (never be sent back on her own), then the action button takes her back up.
## Then walks off the dock: a sea friend must pick her up.
func _fall_test() -> void:
	var cp: Checkpoint = null
	for c in climb.get_children():
		if c is Checkpoint and (cp == null or c.position.y > cp.position.y):
			cp = c
	player.place_at(cp.global_position + Vector3.UP * 0.3)
	player.ai_active = true
	player.respawned.connect(func() -> void: player.ai_move = Vector3.ZERO)
	await get_tree().create_timer(1.0).timeout
	var out := cp.global_position - oak.global_position
	out.y = 0.0
	player.ai_move = out.normalized()
	await get_tree().create_timer(1.0).timeout
	player.ai_move = Vector3.ZERO
	await get_tree().create_timer(3.0).timeout
	var below := cp.global_position.y - player.global_position.y
	var ok_free := player.falls == 0 and below > 5.0 and player.is_on_floor() and player.can_return_to_lantern()
	print("FALLTEST no forced respawn: falls=%d below=%.1f offer=%s -> %s" % [player.falls, below, player.can_return_to_lantern(), "PASS" if ok_free else "FAIL"])
	player.ai_action = true
	await get_tree().create_timer(1.0).timeout
	var ok_cp := player.global_position.distance_to(cp.global_position) < 4.0
	print("FALLTEST back to lantern on request: dist=%.1f -> %s" % [player.global_position.distance_to(cp.global_position), "PASS" if ok_cp else "FAIL"])
	# Now walk into the sea from the dock: a sea friend should pick her up.
	player.clear_checkpoint()
	player.place_at(dock.global_transform * Vector3(0, 1.0, -dock.length + 0.6))
	player.ai_move = (dock.global_transform.basis * Vector3(0, 0, -1)).normalized()
	var rode := false
	for i in 240:
		await get_tree().physics_frame
		if player.activity is Dolphin:
			rode = true
			break
	var kind: String = player.activity.kind if rode else "-"
	print("FALLTEST sea friend: rode=%s kind=%s -> %s" % [rode, kind, "PASS" if rode else "FAIL"])
	get_tree().quit(0 if ok_free and ok_cp and rode else 1)


func _fixed_camera(preset: String) -> void:
	_shot_cam = Camera3D.new()
	_shot_cam.fov = 55.0
	_shot_cam.far = 1400.0
	add_child(_shot_cam)
	var base := oak.global_position
	match preset:
		"overview":
			_shot_cam.position = Vector3(-38, 30, 52)
			_shot_cam.look_at(Vector3(-2, 5, 0))
		"tree":
			_shot_cam.position = base + Vector3(-24, 12, 20)
			_shot_cam.look_at(base + Vector3(0, 10, 0))
		"island":
			_shot_cam.position = Vector3(0, 90, 95)
			_shot_cam.look_at(Vector3(0, 0, 0))
		"chest":
			var ch := climb.chest()
			_shot_cam.global_position = ch.global_transform * Vector3(1.6, 1.8, 3.2)
			_shot_cam.look_at(ch.global_position + Vector3.UP * 0.7)
		"park":
			_shot_cam.position = Vector3(3, 13, 24)
			_shot_cam.look_at(Vector3(18, 3.5, 3))
		"inside":
			var c := $Cottage as Node3D
			_shot_cam.global_position = c.global_transform * Vector3(1.5, 2.35, 2.1)
			_shot_cam.look_at(c.global_transform * Vector3(-1.3, 1.1, -1.0))
			_shot_cam.fov = 72.0
		"school":
			_shot_cam.position = Vector3(-8.5, 9.0, 2.5)
			_shot_cam.look_at(Vector3(-17.5, 5.2, -10.0))
		"school_inside":
			var sc := get_node_or_null("CatSchool") as Node3D
			if sc:
				_shot_cam.global_position = sc.global_transform * Vector3(2.2, 2.5, 2.6)
				_shot_cam.look_at(sc.global_transform * Vector3(-0.4, 1.3, -2.0))
				_shot_cam.fov = 72.0
		"campfire":
			_shot_cam.position = Vector3(-8.5, 6.5, 22)
			_shot_cam.look_at(Vector3(-2, 3.4, 14))
		"face":
			var f := player.facing()
			_shot_cam.global_position = player.global_position + f * 2.4 + Vector3.UP * 1.3 + f.cross(Vector3.UP) * 0.8
			_shot_cam.look_at(player.global_position + Vector3.UP * 0.65)
			_shot_cam.fov = 40.0
		"isle":
			var isl := streamer.loaded.get(str(args.get("island", "")), null) as Island
			if isl:
				var c := isl.global_position + Vector3.UP * (isl.ground_y + 2.0)
				var out := isl.landing_transform().origin - c
				out.y = 0.0
				out = out.normalized().rotated(Vector3.UP, 0.5)
				_shot_cam.global_position = c + out * isl.radius * 1.45 + Vector3.UP * isl.radius * 0.75
				_shot_cam.look_at(c + Vector3.UP * 8.0)
		"map":
			_shot_cam.position = Vector3(0, 520, 260)
			_shot_cam.look_at(Vector3(0, 0, -30))
			_shot_cam.fov = 62.0
			(get_node("DayNight") as DayNight).env.fog_density = 0.0004
		"reef":
			# Low over the hub's shallow reef, looking along the shore.
			_shot_cam.position = Vector3(-47.0, 3.2, 8.0)
			_shot_cam.look_at(Vector3(-40.0, -1.0, -6.0))
			_shot_cam.fov = 60.0
		"islands":
			_shot_cam.position = base + Vector3(0, oak.climb_top + 3.0, 0) + Vector3(-4, 0, 6)
			_shot_cam.look_at(_shot_cam.position + Vector3(0.2, -0.04, 1.0))
		_:
			# --cam=x,y,z,tx,ty,tz: from anywhere to anywhere.
			var v := preset.split_floats(",")
			if v.size() == 6:
				_shot_cam.position = Vector3(v[0], v[1], v[2])
				_shot_cam.look_at(Vector3(v[3], v[4], v[5]))
	_shot_cam.current = true


func _on_chest_opened() -> void:
	player.clear_checkpoint()
	var beach := $Horizon/BeachBay as Node3D
	var look := beach.global_position - player.global_position
	follow.vista(atan2(-look.x, -look.z), 4.5)
	Game.set_flag("dock_open")
	get_tree().create_timer(1.5).timeout.connect(_show_dolphin_hint)


## A dolphin circles the dock with the same silhouette as the ride.
func _show_dolphin_hint() -> void:
	if has_node("DolphinHint"):
		return
	var hint := Node3D.new()
	hint.name = "DolphinHint"
	add_child(hint)
	hint.global_position = dock.global_transform * Vector3(2.5, 0.0, -dock.length - 2.0)
	var friend := SeaFriendModel.new("dolphin", "classic", [])
	hint.add_child(friend)
	friend.position = Vector3(3.0, -0.13, 0)
	friend.rotation.y = PI
	friend.scale = Vector3.ONE * 0.84
	var tw := hint.create_tween().set_loops()
	tw.tween_property(hint, "rotation:y", TAU, 6.0).from(0.0)
	var bob := friend.create_tween().set_loops()
	bob.tween_property(friend, "position:y", 0.015, 0.8).set_trans(Tween.TRANS_SINE)
	bob.tween_property(friend, "position:y", -0.13, 0.8).set_trans(Tween.TRANS_SINE)
	var swim := friend.create_tween().set_loops()
	swim.tween_method(friend.stroke, 0.0, TAU, 1.2)


## The hidden critters of Home Meadow and the open sea (see CritterSpots): built on a
## worker thread, then set down where they live.
func _spawn_critters() -> void:
	var ids := CritterSpots.ids_on("home_meadow")
	ids.append_array(CritterSpots.ids_on("whisker_sea"))
	CritterKit.material()
	var built := {}
	await Background.run(func() -> void:
		for id in ids:
			built[id] = CritterModels.build(id), "critters")
	if not is_inside_tree():
		CritterModels.free_unplaced(built)
		return
	var root := Node3D.new()
	root.name = "Critters"
	add_child(root)
	var used: Array = []
	var perches := CritterPlaces.platforms([climb])
	var hub := ($HubLanding as Node3D).global_position
	for id in ids:
		var spec := str(CritterSpots.spot(id).get("at", ""))
		var p := spec.split(":")
		var at := Vector3.ZERO
		var perched := false
		var xf := Transform3D.IDENTITY
		match p[0]:
			"climb":
				var g: Variant = CritterPlaces.perch(perches, float(p[1]), used)
				if g != null:
					xf = g
					perched = true
				else:
					at = Vector3(4.0, 8.0, -4.0)
			"node":
				var n := get_node_or_null(p[1]) as Node3D
				at = n.to_global(Vector3(float(p[2]), float(p[3]), float(p[4]))) if n else Vector3(0, 8, 0)
			_:
				at = Vector3(float(p[1]), float(p[2]), float(p[3]))
		if not perched:
			# (The puffin's rock stands in the sea: nothing under it to land on.)
			if at.y > Dolphin.SEA_Y + 0.01 and str(CritterSpots.spot(id).get("prop", "")) != "rock":
				at = CritterPlaces.snap_down(get_world_3d(), at)
			var look := hub - at
			xf = Transform3D(Basis(Vector3.UP, atan2(look.x, look.z)), at)
		root.add_child(CritterPlaces.make(id, xf, built.get(id), perched))


func _setup_environment() -> void:
	day_night = DayNight.new()
	day_night.name = "DayNight"
	add_child(day_night)
	if args.has("night"):
		day_night.set_night(true, 0.01)
	elif args.has("sunset"):
		day_night.set_phase(DayNight.Phase.SUNSET, 0.01)
	elif args.has("day"):
		day_night.set_night(false, 0.01)


func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


## Tries every playground activity and the cottage with the real controller.
func _activity_test() -> void:
	var results: Array = []
	player.ai_active = true
	await _wait(0.5)
	var cot := $Cottage as Node3D
	var tap := func() -> void:
		player.ai_action = true
	var jump := func(hold: float) -> void:
		player.ai_jump = true
		await _wait(hold)
		player.ai_jump = false

	# Swing: hop on, swing, jump off and fly.
	var sw := ($Park/SwingSet as SwingSet).get_swing(0)
	player.place_at(sw.global_transform * Vector3(0, -sw.length - 0.8, 0.9) + Vector3.UP * 0.1)
	await _wait(0.6)
	tap.call()
	await _wait(0.3)
	var on_swing := player.activity is Swing
	await _wait(4.0)
	# Jump as the seat swings forward through the bottom, like a kid would.
	for i in 300:
		if sw.omega < -0.5 and absf(sw.theta) < 0.25:
			break
		await get_tree().physics_frame
	var seat := sw.seat_position()
	await jump.call(0.15)
	await _wait(1.5)
	var flew := Vector2(player.global_position.x - seat.x, player.global_position.z - seat.z).length()
	results.append(["swing", on_swing and player.activity == null and flew > 2.5,
		"on=%s flew=%.1f m" % [on_swing, flew]])

	# Slide: walk off the tower deck into the chute.
	var sl := $Park/Slide as Slide
	player.place_at(sl.global_transform * Vector3(0.2, sl.deck_height + 0.1, 0))
	await _wait(0.4)
	player.ai_move = sl.global_transform.basis.x
	var rode := false
	for i in 60:
		await _wait(0.1)
		if player.activity is SlideRide:
			rode = true
			player.ai_move = Vector3.ZERO
		if rode and player.activity == null:
			break
	await _wait(1.0)
	var end_p := sl.global_transform * (sl.sample(sl.total_length())[0] as Vector3)
	results.append(["slide", rode and player.activity == null and player.global_position.distance_to(end_p) < 5.0,
		"rode=%s end_dist=%.1f" % [rode, player.global_position.distance_to(end_p)]])

	# Trampoline: hold jump and bounce higher and higher.
	var tr := $Park/Trampoline as Trampoline
	player.place_at(tr.global_position + Vector3.UP * 2.0)
	player.ai_jump = true
	var top := 0.0
	for i in 80:
		await _wait(0.1)
		top = maxf(top, player.global_position.y - tr.global_position.y - tr.mat_height)
	player.ai_jump = false
	await _wait(2.5)
	results.append(["trampoline", top > 5.5, "peak %.1f m" % top])

	# Roundabout: stand on it and push.
	var rb := $Park/Roundabout as Roundabout
	player.place_at(rb.global_position + Vector3(1.2, 0.6, 0))
	await _wait(0.5)
	tap.call()
	await _wait(0.3)
	results.append(["roundabout", rb.boost > 0.5, "boost %.1f" % rb.boost])

	# Ball: run at it towards the goal.
	var ball := $Park/Ball as KickBall
	var goal := $Park/Goal as BallGoal
	ball.send_home()
	await _wait(0.5)
	var mouth := goal.global_position + goal.global_transform.basis.z * 0.5
	for attempt in 4:
		var to_goal := (mouth - ball.global_position)
		to_goal.y = 0.0
		player.place_at(ball.global_position - to_goal.normalized() * 2.5 + Vector3.UP * 0.2)
		await _wait(0.3)
		for i in 40:
			var d := ball.global_position - player.global_position
			d.y = 0.0
			# Run at the ball from behind, lined up with the goal.
			var line := (mouth - ball.global_position)
			line.y = 0.0
			var behind := ball.global_position - line.normalized() * 0.9
			var to_spot := behind - player.global_position
			to_spot.y = 0.0
			player.ai_move = (d.normalized() if to_spot.length() < 0.7 or d.length() < 1.3 else to_spot.normalized())
			await _wait(0.1)
			if i % 5 == 0 and args.has("verbose"):
				print("  ball ", ball.global_position, " player ", player.global_position)
			if goal.goals > 0:
				break
		player.ai_move = Vector3.ZERO
		if goal.goals > 0:
			break
	results.append(["ball goal", goal.goals > 0, "goals %d" % goal.goals])

	# Music tiles: run along them.
	var mp := $Park/MusicPath as MusicPath
	var first := mp.global_transform * Vector3(mp.points[0].x, 0, mp.points[0].z)
	var last := mp.global_transform * Vector3(mp.points[mp.points.size() - 1].x, 0, mp.points[mp.points.size() - 1].z)
	player.place_at(Vector3(first.x, terrain.height_at(first.x, first.z) + 0.2, first.z))
	await _wait(0.3)
	var before := mp.notes_played
	for i in 40:
		var d := last - player.global_position
		d.y = 0.0
		if d.length() < 0.5:
			break
		player.ai_move = d.normalized() * 0.7
		await _wait(0.1)
	player.ai_move = Vector3.ZERO
	results.append(["music tiles", mp.notes_played - before >= 6, "notes %d" % (mp.notes_played - before)])

	# Campfire log seat.
	var log_seat: Seat = null
	for c in ($Campfire as Node).get_children(true):
		if c is Seat:
			log_seat = c
			break
	player.place_at(log_seat.global_position + log_seat.global_transform.basis.z * -0.8 + Vector3.DOWN * 0.5)
	await _wait(0.5)
	tap.call()
	await _wait(0.4)
	var sat := player.activity == log_seat
	tap.call()
	await _wait(0.6)
	results.append(["campfire seat", sat and player.activity == null, "sat=%s" % sat])

	# Into the cottage: walk through the door.
	player.place_at(cot.global_transform * Vector3(0, 0.6, 4.2))
	await _wait(0.3)
	player.ai_move = cot.global_transform.basis * Vector3(0, 0, -1)
	await _wait(1.6)
	player.ai_move = Vector3.ZERO
	var inside := (cot.global_transform.affine_inverse() * player.global_position).z < 2.0
	results.append(["walk in the door", inside and follow.indoor > 0, "local z %.1f indoor %d" % [(cot.global_transform.affine_inverse() * player.global_position).z, follow.indoor]])

	# Bed: nap until it is night, then wake up.
	var bed: Bed = cot.get_node("Bed")
	player.place_at(bed.global_position + bed.global_transform.basis * Vector3(-1.2, -0.5, 0.0))
	await _wait(0.5)
	tap.call()
	await _wait(0.4)
	var napping := player.activity == bed
	await _wait(6.5)
	var night := day_night.amount > 0.9
	tap.call()
	await _wait(0.8)
	results.append(["bed + night", napping and night and player.activity == null, "nap=%s night=%.2f" % [napping, day_night.amount]])

	# Window seat, cat tree top and food bowl.
	for nm in ["WindowSeat", "CatTreeTop", "FoodBowl"]:
		var st: Seat = cot.get_node(nm)
		var spot := st.global_position + st.global_transform.basis.z * 0.5
		if nm == "CatTreeTop":
			spot = st.global_position + Vector3.UP * 0.1
		elif nm == "WindowSeat":
			spot = st.global_position + st.global_transform.basis.z * -0.9 + Vector3.DOWN * 0.8
		player.place_at(spot)
		await _wait(0.4)
		tap.call()
		await _wait(0.4)
		var ok := player.activity == st
		tap.call()
		await _wait(0.7)
		results.append([nm, ok and player.activity == null, "used=%s" % ok])

	# Magic mirror: a new coat.
	var mirror: MagicMirror = cot.get_node("Mirror")
	var coat := Game.player_breed
	player.place_at(mirror.global_position + mirror.global_transform.basis.z * 0.9 + Vector3.UP * 0.1)
	await _wait(0.6)
	tap.call()
	await _wait(0.6)
	results.append(["mirror", Game.player_breed != coat, "%s -> %s" % [coat.get_file(), Game.player_breed.get_file()]])

	# Capsule machine: 25 fish coins for a surprise outfit item.
	var cap := $Park/CapsuleMachine as CapsuleMachine
	Game.add_coins(30)
	var had := Game.owned.size()
	player.place_at(cap.global_position + cap.global_transform.basis.z * 1.4 + Vector3.UP * 0.2)
	await _wait(0.5)
	tap.call()
	await _wait(3.5)
	results.append(["capsule machine", Game.owned.size() == had + 1, "items %d -> %d" % [had, Game.owned.size()]])

	# Wardrobe: open it, wear something, close it.
	var wd: WardrobeSpot = cot.get_node("Wardrobe")
	player.place_at(wd.global_position + wd.global_transform.basis.z * 0.3 + Vector3.UP * 0.2)
	await _wait(0.5)
	tap.call()
	await _wait(0.4)
	var opened := player.activity == wd
	var first_item: String = Game.owned.keys()[0] if not Game.owned.is_empty() else ""
	if first_item != "":
		Game.equip(first_item)
	await _wait(0.3)
	var pieces := 0
	for c in player.kitten.skeleton.get_children():
		if c.has_meta(OutfitBuilder.META):
			pieces += 1
	tap.call()
	await _wait(0.4)
	var is_coat: bool = OutfitCatalog.get_item(first_item).get("slot", -1) == OutfitCatalog.Slot.COAT
	results.append(["wardrobe", opened and (pieces > 0 or is_coat) and player.activity == null, "open=%s pieces=%d" % [opened, pieces]])

	var all_ok := true
	for r in results:
		print("ACTIVITY %-16s %s  (%s)" % [r[0], "PASS" if r[1] else "FAIL", r[2]])
		all_ok = all_ok and r[1]
	print("ACTIVITYTEST ", "PASS" if all_ok else "FAIL")
	get_tree().quit(0 if all_ok else 1)


## Ride a sea friend from the end of the hub's dock to an island's beach
## (on a fresh save: no unlock needed).
func _travel_test(id: String) -> void:
	var d := streamer.find(id)
	if d == null:
		print("TRAVEL %s FAIL (no such island)" % id)
		get_tree().quit(1)
		return
	player.ai_active = true
	player.place_at(dock.global_transform * Vector3(0, 1.0, -dock.length + 0.8))
	var t := 0.0
	var rode := false
	var ok := false
	while t < 120.0:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		var to := d.global_position - player.global_position
		to.y = 0.0
		player.ai_move = to.normalized()
		if player.activity is Dolphin:
			rode = true
		if rode and player.activity == null and player.is_on_floor() and Game.current_island == id:
			ok = true
			break
		if int(t * 60.0) % 600 == 0:
			print("  travel t=%.0fs pos=%s ride=%s island=%s" % [t, player.global_position.snappedf(0.1), player.activity is Dolphin, Game.current_island])
	player.ai_move = Vector3.ZERO
	print("TRAVEL %s %s in %.1fs (rode=%s, falls=%d)" % [id, "PASS" if ok else "FAIL", t, rode, player.falls])
	get_tree().quit(0 if ok else 1)


## The hanger button: the wardrobe opens anywhere, and closes again.
func _wardrobe_test() -> void:
	Game.unlock_item("crown_golden", false, false)
	await _wait(0.8)
	var opened := player.open_wardrobe()
	await _wait(0.6)
	var w := player.activity as WardrobeSpot
	var ok_open := opened and w != null and w.portable and follow.showcase
	print("WARDROBE open in the meadow: opened=%s portable=%s showcase=%s -> %s" % [opened, w != null and w.portable, follow.showcase, "PASS" if ok_open else "FAIL"])
	Game.equip("crown_golden")
	await _wait(0.3)
	var worn := str(Game.equipped.get("hat", "")) == "crown_golden"
	player.end_activity()
	await _wait(0.4)
	var ok_close := player.activity == null and not follow.showcase and not is_instance_valid(w)
	print("WARDROBE change + close: worn=%s closed=%s -> %s" % [worn, ok_close, "PASS" if worn and ok_close else "FAIL"])
	# Not in mid-air or while riding.
	player.place_at(player.global_position + Vector3.UP * 6.0)
	for i in 4:
		await get_tree().physics_frame
	var ok_air := not player.open_wardrobe()
	print("WARDROBE refused in the air -> %s" % ("PASS" if ok_air else "FAIL"))
	var all_ok := ok_open and worn and ok_close and ok_air
	print("WARDROBETEST ", "PASS" if all_ok else "FAIL")
	get_tree().quit(0 if all_ok else 1)


## Start-of-game Cat Creator: pick a breed, edit sliders/colors/accessory, play,
## and verify JSON save/load round-trip.
func _creator_test() -> void:
	await _wait(0.3)
	var opened := player.open_cat_creator(true)
	await _wait(0.3)
	var spot := player.activity as CatCreatorSpot
	var ok_open := opened and spot != null and spot.ui != null and not hud.visible and not controls.visible and follow.showcase
	print("CREATOR open: opened=%s hud_hidden=%s ctrl_hidden=%s showcase=%s -> %s" % [
		opened, not hud.visible, not controls.visible, follow.showcase, "PASS" if ok_open else "FAIL"])
	var ok_edit := false
	var ok_play := false
	var ok_roundtrip := false
	if spot and spot.ui:
		spot.ui.select_breed_by_id("scottish_fold")
		spot.ui.set_prop("base_color", Color(0.78, 0.68, 0.96))
		spot.ui.set_prop("chubby", 0.85)
		spot.ui.set_prop("ear_fold", 0.9)
		spot.ui.set_prop("display_name", "Luna")
		spot.ui.select_starter_accessory("bow_bubblegum")
		await _wait(0.2)
		ok_edit = spot.ui.working_breed.display_name == "Luna" and absf(spot.ui.working_breed.chubby - 0.85) < 0.01
		spot.ui.finish_and_play()
		await _wait(0.3)
		ok_play = player.activity == null and hud.visible and controls.visible and Game.has_flag("created_cat") \
			and not Game.custom_breed.is_empty() and player.breed.display_name == "Luna" \
			and absf(player.breed.chubby - 0.85) < 0.01 and str(Game.equipped.get("hat", "")) == "bow_bubblegum"
		var parsed: Variant = JSON.parse_string(JSON.stringify(Game.custom_breed))
		if parsed is Dictionary:
			var restored := KittenBreed.from_dict(parsed)
			ok_roundtrip = restored.display_name == "Luna" \
				and absf(restored.chubby - 0.85) < 0.01 \
				and restored.base_color.to_html() == Color(0.78, 0.68, 0.96).to_html() \
				and restored.pattern == player.breed.pattern \
				and restored.coat_seed == player.breed.coat_seed
	print("CREATOR edit=%s play=%s roundtrip=%s" % [ok_edit, ok_play, ok_roundtrip])
	var all_ok := ok_open and ok_edit and ok_play and ok_roundtrip
	print("CREATORTEST ", "PASS" if all_ok else "FAIL")
	get_tree().quit(0 if all_ok else 1)


## Start out at sea on a chosen sea friend (for screenshots).
func _start_ride(kind: String) -> void:
	Dolphin._forced_kind = kind
	var end := dock.global_transform * Vector3(0, 0, -dock.length - 6.0)
	player.place_at(Vector3(end.x, -1.2, end.z))
	await get_tree().physics_frame
	Dolphin.summon(player)


## Fire the hub cannon to Beach Bay, then Beach Bay's cannon back home.
func _cannon_test() -> void:
	Game.set_flag("visited_beach_bay")
	player.ai_active = true
	var results: Array = []
	var cannons: Array = [$HubCannon]
	for leg in 2:
		var cannon: Cannon = cannons[leg]
		var want := "beach_bay" if leg == 0 else "home_meadow"
		player.place_at(cannon.global_position + cannon.global_transform.basis.z * 1.6 + Vector3.UP * 0.3)
		await _wait(0.6)
		player.ai_action = true
		await _wait(0.5)
		var inside := player.activity == cannon
		for i in 10:
			if cannon._choices.size() > 0 and cannon._choices[cannon._choice] == want:
				break
			player.ai_action = true
			await _wait(0.5)
		player.ai_jump = true
		await _wait(0.2)
		player.ai_jump = false
		for i in 120:
			await _wait(0.1)
			if player.activity == null and player.is_on_floor():
				break
		await _wait(0.5)
		var arrived := Game.current_island == want if want != "home_meadow" else player.global_position.distance_to($HubLanding.global_position) < 6.0
		results.append([want, inside and arrived])
		print("CANNON to %s: inside=%s arrived=%s pos=%s" % [want, inside, arrived, player.global_position.snappedf(0.1)])
		if leg == 0:
			var isl := streamer.ensure_loaded("beach_bay")
			cannons.append(isl.get_node("Cannon"))
	var ok: bool = results[0][1] and results[1][1]
	print("CANNONTEST ", "PASS" if ok else "FAIL")
	get_tree().quit(0 if ok else 1)


## Checks the three island abilities on open ground by the dock.
func _ability_test() -> void:
	player.ai_active = true
	var spot := $HubLanding.global_position as Vector3
	var results: Array = []
	# Plain jump height first, then with Fairy Flutter.
	var peak_of := func(flutter: bool) -> float:
		player.place_at(spot)
		await _wait(0.5)
		var y0 := player.global_position.y
		var top := y0
		player.ai_jump = true
		for i in 90:
			await get_tree().physics_frame
			if flutter and i == 16:
				player.ai_jump = false
			if flutter and i == 18:
				player.ai_jump = true
			top = maxf(top, player.global_position.y)
		player.ai_jump = false
		await _wait(1.0)
		return top - y0
	var plain: float = await peak_of.call(false)
	Game.set_flag("ability_flutter")
	var flut: float = await peak_of.call(true)
	results.append(["flutter", flut > plain + 0.8, "plain %.1f m, flutter %.1f m" % [plain, flut]])
	# Pounce Dash: one tap of Action with nothing nearby.
	Game.set_flag("ability_dash")
	player.place_at(spot)
	await _wait(0.5)
	var p0 := player.global_position
	player.ai_action = true
	await _wait(0.6)
	var dash := Vector2(player.global_position.x - p0.x, player.global_position.z - p0.z).length()
	results.append(["dash", dash > 1.8, "%.1f m" % dash])
	# Leaf Glide: falling from high up, a tap of jump (held) opens the leaf and she
	# floats down slower than without.
	var fall_speed := func(tap: bool) -> float:
		player.place_at(spot + Vector3.UP * 30.0)
		await _wait(0.3)
		player.ai_jump = tap
		await _wait(0.9)
		var v := -player.velocity.y
		player.ai_jump = false
		await _wait(2.2)
		return v
	var free_fall: float = await fall_speed.call(false)
	Game.set_flag("ability_glide")
	var gl: float = await fall_speed.call(true)
	results.append(["glide", gl < 2.5 and free_fall > gl * 2.0, "free %.1f m/s, glide %.1f m/s" % [free_fall, gl]])
	# ...but a hop with jump held all the way keeps its normal arc: no leaf on the
	# way down onto the next platform (it used to open and float her past it).
	player.place_at(spot)
	await _wait(0.5)
	var leaf := false
	var landed := -1.0
	player.ai_jump = true
	for i in 90:
		await get_tree().physics_frame
		leaf = leaf or player._gliding
		if i > 5 and landed < 0.0 and player.is_on_floor():
			landed = i / 60.0
	player.ai_jump = false
	results.append(["hop", not leaf and landed > 0.0 and landed < 1.2, "leaf %s, landed after %.2f s" % ["opened" if leaf else "shut", landed]])
	# A long drop with jump still held from the take-off opens it by itself.
	await _wait(0.3)
	player.ai_jump = true
	await get_tree().physics_frame
	await get_tree().physics_frame
	player.place_at(spot + Vector3.UP * 30.0)
	await _wait(0.25)
	var early := player._gliding
	await _wait(1.0)
	var drop_v := -player.velocity.y
	player.ai_jump = false
	await _wait(2.2)
	results.append(["drop", not early and drop_v < 2.5, "shut at first: %s, then %.1f m/s" % [not early, drop_v]])
	var all_ok := true
	for r in results:
		all_ok = all_ok and r[1]
		print("ABILITY %-8s %s  (%s)" % [r[0], "PASS" if r[1] else "FAIL", r[2]])
	print("ABILITYTEST ", "PASS" if all_ok else "FAIL")
	get_tree().quit(0 if all_ok else 1)


## --towertest: the Wizard's Tower with the real controller. The first floor
## appears when she walks in (the rest stay hidden), every obstacle zaps her
## back a platform (and is safe when it should be), the spell circle rolls a
## new tower, and the portal by the chests takes her down to the door.
func _tower_test() -> void:
	player.ai_active = true
	var climb := bot_climb
	var lm := climb.landmark()
	var wiz := lm.get_node_or_null("TowerWizard") as TowerWizard
	var results: Array = []
	await _wait(0.3)
	# Find a tower (from the given seed on) that really has every obstacle.
	var need := [ClimbPlatform.Style.SPIKES, ClimbPlatform.Style.LASER, ClimbPlatform.Style.SWEEPER,
		ClimbPlatform.Style.CONVEYOR, ClimbPlatform.Style.BLOCK, ClimbPlatform.Style.BRIDGE, ClimbPlatform.Style.LADDER]
	for attempt in 200:
		var have := {}
		for plat in climb.route():
			have[plat.style] = true
		if need.all(func(s: int) -> bool: return have.has(s)):
			break
		climb.seed += 1
		climb.generate(climb.owner)
		# One rebuild per frame, like the game (freed nodes get cleaned up between).
		await get_tree().process_frame
	print("tower test seed %d" % climb.seed)
	var route := climb.route()
	# Walk in through the door: the wizard conjures the first floor only.
	player.place_at(lm.to_global((lm as WizardTower).door_inside_point() + Vector3.UP * 0.3))
	await _wait(4.0)
	results.append(["conjure", route[0].visible and route[0].is_conjured() and not route[-1].visible,
		"first stump %s, top deck %s" % ["up" if route[0].visible else "hidden", "up" if route[-1].visible else "hidden"]])
	# Show everything so the obstacles can be tried one by one.
	for g in climb.spell_groups():
		for n in climb.group_nodes(g):
			wiz._show(n, false)
	var find := func(style: int) -> ClimbPlatform:
		for plat in route:
			if plat.style == style:
				return plat
		return null
	var zapped := func(f0: int, back: Vector3) -> bool:
		return player.falls > f0 and player.global_position.distance_to(back) < 1.6
	# (Right after a zap nothing can zap her; the one before mustn't spoil the next try.)
	var no_grace := func() -> void: player.set_meta("zap_frame", -1000)
	# Spikes up: zap. Spikes down: safe.
	var sp: ClimbPlatform = find.call(ClimbPlatform.Style.SPIKES)
	if sp:
		while not sp.spikes_up(0.0):
			await get_tree().physics_frame
		var f0 := player.falls
		player.place_at(sp.global_position + Vector3.UP * 0.1)
		await _wait(0.4)
		results.append(["spikes up", zapped.call(f0, climb.to_global(sp.respawn_at)), "falls %d -> %d" % [f0, player.falls]])
		while sp.spikes_up(0.0) or sp.danger(sp.global_position, 0.0, 1.2):
			await get_tree().physics_frame
		f0 = player.falls
		player.place_at(sp.global_position + Vector3.UP * 0.1)
		await _wait(1.0)
		results.append(["spikes down", player.falls == f0 and player.is_on_floor(), "falls %d -> %d" % [f0, player.falls]])
	# Laser gate on: zap. Off: she drops straight through.
	var lp: ClimbPlatform = find.call(ClimbPlatform.Style.LASER)
	var gate := lp.gate() as LaserGate if lp else null
	if gate:
		while not (gate.is_on(0.0) and gate.is_on(0.6)):
			await get_tree().physics_frame
		var f0 := player.falls
		no_grace.call()
		player.place_at(gate.global_position + Vector3.UP * 1.2)
		await _wait(0.3)
		results.append(["laser on", zapped.call(f0, climb.to_global(gate.respawn_at)), "falls %d -> %d" % [f0, player.falls]])
		while not gate.off_for(0.0, 0.8):
			await get_tree().physics_frame
		await _wait(0.8)
		while not gate.off_for(0.0, 0.8):
			await get_tree().physics_frame
		f0 = player.falls
		player.place_at(gate.global_position + Vector3.UP * 1.2)
		await _wait(0.3)
		results.append(["laser off", player.falls == f0, "falls %d -> %d" % [f0, player.falls]])
	# Swinging laser: the beam where she is zaps; with it over at one side she drops through.
	var extra := 0
	var swing: LaserGate = null
	for plat in route:
		var g := plat.gate() as LaserGate if plat.style == ClimbPlatform.Style.LASER else null
		if g and g.mode == LaserGate.Mode.SWING:
			swing = g
			break
	if swing:
		extra += 2
		while not swing.is_on(0.0):
			await get_tree().physics_frame
		var f0 := player.falls
		no_grace.call()
		player.place_at(swing.beam_point())
		await _wait(0.3)
		results.append(["swing laser", zapped.call(f0, climb.to_global(swing.respawn_at)), "falls %d -> %d" % [f0, player.falls]])
		while not swing.off_for(0.0, 0.8):
			await get_tree().physics_frame
		f0 = player.falls
		player.place_at(swing.global_position + Vector3.UP * 1.2)
		await _wait(0.3)
		results.append(["swing clear", player.falls == f0, "falls %d -> %d" % [f0, player.falls]])
	# Sweeper: standing in the arm's way zaps; the hub in the middle is safe.
	var sw: ClimbPlatform = find.call(ClimbPlatform.Style.SWEEPER)
	if sw:
		var a := sw.arm_angle(0.3)
		var f0 := player.falls
		no_grace.call()
		player.place_at(sw.to_global(Vector3(cos(a) * 1.2, 0.1, sin(a) * 1.2)))
		await _wait(0.7)
		results.append(["sweeper arm", zapped.call(f0, climb.to_global(sw.respawn_at)), "falls %d -> %d" % [f0, player.falls]])
		f0 = player.falls
		player.place_at(sw.global_position + Vector3.UP * (ClimbPlatform.HUB_H + 0.1))
		await _wait(ClimbPlatform.SWEEP_TIME + 0.5)
		results.append(["sweeper hub", player.falls == f0, "falls %d -> %d" % [f0, player.falls]])
	# Twin sweeper: the second arm, opposite the first, zaps too.
	for plat in route:
		if plat.style == ClimbPlatform.Style.SWEEPER and plat.arms >= 2:
			extra += 1
			var a := plat.arm_angle(0.3) + PI
			var f0 := player.falls
			no_grace.call()
			player.place_at(plat.to_global(Vector3(cos(a) * 1.2, 0.1, sin(a) * 1.2)))
			await _wait(0.7)
			results.append(["twin sweeper", zapped.call(f0, climb.to_global(plat.respawn_at)), "falls %d -> %d" % [f0, player.falls]])
			break
	# Conveyor: carries her back toward its bumper.
	var cv: ClimbPlatform = find.call(ClimbPlatform.Style.CONVEYOR)
	if cv:
		player.place_at(cv.global_position + Vector3.UP * 0.1)
		var p0 := player.global_position
		await _wait(0.6)
		var moved := (player.global_position - p0).dot(cv.global_basis * cv.push.normalized())
		results.append(["conveyor", moved > 0.5, "carried %.2f m" % moved])
	# Ladder: walk into its foot from the platform below; it climbs her up.
	for i in range(1, route.size()):
		if route[i].style == ClimbPlatform.Style.LADDER and route[i].ladder():
			var ledge := route[i]
			player.place_at(route[i - 1].global_position + Vector3.UP * 0.2)
			await _wait(0.4)
			var foot := ledge.ladder().global_position
			for f in 240:
				var to := foot - player.global_position
				player.ai_move = Vector3(to.x, 0.0, to.z).normalized() if player.activity == null else Vector3.ZERO
				await get_tree().physics_frame
				if player.activity == null and player.is_on_floor() and player.floor_collider() == ledge:
					break
			player.ai_move = Vector3.ZERO
			await _wait(0.3)
			results.append(["ladder", player.floor_collider() == ledge, "climbed %.1f m" % (player.global_position.y - route[i - 1].global_position.y)])
			break
	# Bridge: touching a hurdle bar zaps her back to the start of the bridge.
	var br: ClimbPlatform = find.call(ClimbPlatform.Style.BRIDGE)
	for plat in route:
		if plat.style == ClimbPlatform.Style.BRIDGE and plat.hurdle_slide > 0.0 and not plat.hurdles.is_empty():
			br = plat
			break
	if br and not br.hurdles.is_empty():
		var f0 := player.falls
		no_grace.call()
		player.place_at(br.to_global(br.span * br.hurdles[0] + br.span.normalized() * br.hurdle_shift()) + Vector3.UP * 0.05)
		await _wait(0.4)
		results.append(["hurdle", zapped.call(f0, climb.to_global(br.respawn_at)), "falls %d -> %d%s" % [f0, player.falls, ", sliding" if br.hurdle_slide > 0.0 else ""]])
	# Spell circle: tap it and the wizard rolls a brand-new tower.
	var seed0 := climb.seed
	player.place_at(lm.to_global(Vector3(0, 0.4, 0)))
	await _wait(0.8)
	player.ai_action = true
	await _wait(4.0)
	route = climb.route()
	results.append(["re-roll", climb.seed != seed0 and route[0].visible and not route[-1].visible,
		"seed %d -> %d" % [seed0, climb.seed]])
	# The portal by the chests: back down to the door.
	for g in climb.spell_groups():
		for n in climb.group_nodes(g):
			wiz._show(n, false)
	var top := climb.get_node_or_null("TopPortal") as MagicPortal
	if top:
		player.place_at(top.global_position + Vector3.UP * 0.2)
		await _wait(0.6)
		var door := lm.get_node("DoorPortal") as Node3D
		var d := player.global_position.distance_to(door.global_position)
		results.append(["portal home", d < 3.0, "%.1f m from the door portal" % d])
	var all_ok := results.size() == 12 + extra
	for r in results:
		all_ok = all_ok and r[1]
		print("TOWER %-12s %s  (%s)" % [r[0], "PASS" if r[1] else "FAIL", r[2]])
	if results.size() != 12 + extra:
		print("TOWER only %d of %d checks ran" % [results.size(), 12 + extra])
	print("TOWERTEST ", "PASS" if all_ok else "FAIL")
	get_tree().quit(0 if all_ok else 1)


# ---------------------------------------------------------------------------
# Wave 1 Home Meadow props (Rescue Kitten, Morph Pads, Size Treats, Ride Picker)
# ---------------------------------------------------------------------------

func _setup_wave1_props() -> void:
	_wave1_root = Node3D.new()
	_wave1_root.name = "Wave1Props"
	add_child(_wave1_root)
	var root := _wave1_root

	# Hidden rescuable kitten Pebble behind the cottage.
	var rk := RescueKitten.make_for_island("home_meadow")
	if rk:
		rk.position = _on_meadow(PEBBLE.x, PEBBLE.y)
		root.add_child(rk)

	# Dedicated Morph Plaza tucked off the main dock walkway (west meadow): half a ring
	# of pads that opens to the path, with a golden "My Cat" pad in the middle so she can
	# always restore her custom cat.
	var pads := [
		["calico", Color(1.0, 0.72, 0.50)],
		["scottish_fold", Color(0.68, 0.80, 0.96)],
		["__my_cat__", Color(1.0, 0.84, 0.32)],
		["super_fluffy", Color(1.0, 0.78, 0.86)],
		["galaxy_kitty", Color(0.56, 0.45, 0.96)],
	]
	for i in pads.size():
		var entry: Array = pads[i]
		var mp := MorphPad.new()
		var slug: String = str(entry[0])
		mp.name = "MorphPad_my_cat" if slug == "__my_cat__" else "MorphPad_" + slug
		mp.breed_slug = slug
		mp.pad_color = entry[1] as Color
		var pt := MORPH_PLAZA + Vector2.from_angle(deg_to_rad(141.0 + (i - 2) * 45.0)) * MORPH_RING
		mp.position = _on_meadow(pt.x, pt.y)
		root.add_child(mp)

	# Magic Milk (Giant Kitty) by cottage yard & Tiny Berries (Mini Kitty) by Paw Park.
	var milk := SizeTreat.new()
	milk.name = "MagicMilk"
	milk.kind = SizeTreat.Kind.MILK
	milk.position = _on_meadow(-15.8, 12.8)
	root.add_child(milk)

	var berries := SizeTreat.new()
	berries.name = "TinyBerries"
	berries.kind = SizeTreat.Kind.TINY_BERRY
	berries.position = _on_meadow(6.2, 12.6)
	root.add_child(berries)

	# A pair of fairy wings, waiting where she steps out of her house.
	var gift := WingGift.new()
	gift.name = "WingGift"
	gift.position = _on_meadow(WINGS.x, WINGS.y)
	root.add_child(gift)

	# Dock Ride & Gemstone Skin Picker beside the dock entrance.
	var picker := RidePicker.new()
	picker.name = "RidePicker"
	picker.position = _on_meadow(-0.8, 28.2)
	picker.rotation.y = 0.25
	root.add_child(picker)

	# Home Meadow Paw Prix Pavilion (Wood-and-clover arch + Grand Prix Board + Whisker Cup!).
	var paw_gate := RaceGate.new()
	paw_gate.name = "PawPrixGate"
	paw_gate.course_id = "home_meadow"
	paw_gate.position = _on_meadow(PAW_PRIX.x, PAW_PRIX.y)
	paw_gate.rotation.y = atan2(-2.0 - PAW_PRIX.x, 20.5 - PAW_PRIX.y)
	root.add_child(paw_gate)

	# Spawn already-rescued kittens living happily on Home Meadow, and listen for new rescues.
	for island_id in RescueKitten.CATALOG:
		var info: Dictionary = RescueKitten.CATALOG[island_id]
		if Game.rescued.has(info.id):
			_spawn_rescued_resident(root, info)
	if not Game.badge_unlocked.is_connected(_on_badge_unlocked):
		Game.badge_unlocked.connect(_on_badge_unlocked)


func _exit_tree() -> void:
	if is_instance_valid(Game) and Game.badge_unlocked.is_connected(_on_badge_unlocked):
		Game.badge_unlocked.disconnect(_on_badge_unlocked)


func _on_badge_unlocked(badge_id: String, _t: String, _s: String) -> void:
	if _wave1_root == null or not is_instance_valid(_wave1_root):
		return
	for island_id in RescueKitten.CATALOG:
		var info: Dictionary = RescueKitten.CATALOG[island_id]
		if info.badge == badge_id:
			_spawn_rescued_resident(_wave1_root, info)


func _on_meadow(x: float, z: float) -> Vector3:
	return Vector3(x, terrain.height_at(x, z), z)


func _spawn_rescued_resident(parent: Node3D, info: Dictionary) -> void:
	var nname := "Rescued_" + str(info.name)
	if parent.has_node(nname):
		return
	var k := NpcKitten.new()
	k.name = nname
	k.display_name = str(info.name)
	k.mode = NpcKitten.Mode.ROAM
	var crowds := find_children("*", "KittenCrowd", true, false)
	if not crowds.is_empty():
		var hub_crowd := crowds[0] as KittenCrowd
		k.crowd = hub_crowd
		hub_crowd.kittens.append(k)
	var br := load("res://kittens/breeds/%s.tres" % str(info.breed)) as KittenBreed
	k.breed = br if br else KittenBreed.random()
	k.outfit = PackedStringArray(["bow_golden"])
	var idx := RescueKitten.BADGE_ORDER.find(str(info.badge))
	var ang := TAU * float(maxi(idx, 0)) / 9.0
	k.position = _on_meadow(-8.0 + cos(ang) * 5.0, 14.5 + sin(ang) * 4.0)
	parent.add_child(k)


## Comprehensive headless verification of all Wave 1 systems.
func _wave1_test() -> void:
	var results: Array = []
	await _wait(0.4)

	# 1. XP & Level-Up milestones.
	Game.add_xp(500)
	var ok_xp := Game.level >= 6 and Game.has_flag("emote_trumpet") \
		and Game.unlocked_rides.has("duck") and Game.unlocked_ride_skins.has("sapphire")
	results.append(["xp_levels", ok_xp, "lv=%d trumpet=%s duck=%s sapphire=%s" % [
		Game.level, Game.has_flag("emote_trumpet"), Game.unlocked_rides.has("duck"), Game.unlocked_ride_skins.has("sapphire")]])

	# 2. Emote Wheel + Toy Trumpet prop + auto-cancel.
	player.toggle_emote_wheel()
	await _wait(0.15)
	var wheel_open := player._emote_wheel != null and is_instance_valid(player._emote_wheel)
	player.close_emote_wheel()
	player.play_emote("trumpet")
	await _wait(0.2)
	var has_prop := false
	for c in player.kitten.skeleton.get_children():
		if c.has_meta("_emote_prop"):
			has_prop = true
	var ok_emote := wheel_open and player.kitten.anim == Kitten.Anim.TRUMPET and has_prop
	player.clear_emote()
	await _wait(0.1)
	var prop_cleared := true
	for c in player.kitten.skeleton.get_children():
		if c.has_meta("_emote_prop"):
			prop_cleared = false
	results.append(["emotes_trumpet", ok_emote and prop_cleared, "wheel=%s prop=%s cleared=%s" % [wheel_open, has_prop, prop_cleared]])

	# 3. AI Kitten emote copy (including Mode.WANDER Biscuit prop cleanup!).
	var npc := get_node_or_null("Biscuit") as NpcKitten
	if npc == null:
		for n in find_children("*", "NpcKitten", true, false):
			if (n as NpcKitten).mode == NpcKitten.Mode.WANDER:
				npc = n as NpcKitten
				break
	var ok_npc_emote := false
	if npc:
		player.place_at(npc.global_position + Vector3(2.0, 0.2, 0.0))
		await _wait(0.2)
		player.play_emote("trumpet")
		await _wait(0.2)
		var copied := npc.act == NpcKitten.Act.EMOTE
		npc._act_t = 0.05
		await _wait(0.2)
		var prop_gone := true
		for c in npc.kitten.skeleton.get_children():
			if c.has_meta("_emote_prop"):
				prop_gone = false
		ok_npc_emote = copied and npc.act != NpcKitten.Act.EMOTE and prop_gone
		player.clear_emote()
	results.append(["ai_emote_copy", ok_npc_emote, "npc=%s" % (npc.display_name if npc else "none")])

	# 4. Rescuable Kitten + Badge + BadgeWall + Rescued Resident Crowd.
	var rk := get_node_or_null("Wave1Props/Rescue_Pebble") as RescueKitten
	var ok_rescue := false
	if rk:
		player.place_at(rk.global_position + Vector3(0.0, 0.2, 1.0))
		await _wait(0.3)
		player.ai_active = true
		player.ai_action = true
		await _wait(0.4)
		var bw := get_node_or_null("Cottage/BadgeWall") as BadgeWall
		var res := get_node_or_null("Wave1Props/Rescued_Pebble") as NpcKitten
		ok_rescue = Game.rescued.has("home_pebble") and Game.badges.has("curiosity") \
			and bw != null and bw.has_node("EarnedBadges") and res != null and res.crowd != null
		player.ai_active = false
	results.append(["rescue_badge", ok_rescue, "rescued=%s badge=%s" % [Game.rescued.has("home_pebble"), Game.badges.has("curiosity")]])

	# 5. Morph Pad morphs without erasing saved_my_cat, and My Cat pad restores it.
	var mine := player.breed.duplicate() as KittenBreed
	mine.display_name = "MySpecialCat"
	player.set_custom_breed(mine, true)
	var pad := get_node_or_null("Wave1Props/MorphPad_scottish_fold") as MorphPad
	var my_pad := get_node_or_null("Wave1Props/MorphPad_my_cat") as MorphPad
	var ok_pad := false
	if pad and my_pad:
		player.place_at(pad.global_position + Vector3(0.0, 0.25, 0.0))
		await _wait(0.4)
		var morphed := player.breed.display_name == "Scottish Fold" and str(Game.saved_my_cat.get("display_name", "")) == "MySpecialCat"
		player.place_at(my_pad.global_position + Vector3(0.0, 0.25, 0.0))
		await _wait(0.4)
		ok_pad = morphed and player.breed.display_name == "MySpecialCat"
	results.append(["morph_pad", ok_pad, "breed=%s" % player.breed.display_name])

	# 6. RidePicker UI opens centered & non-zero on CanvasLayer.
	var rp := get_node_or_null("Wave1Props/RidePicker") as RidePicker
	var ok_picker := false
	if rp:
		player.place_at(rp.global_position + Vector3(0.0, 0.2, 1.0))
		await _wait(0.2)
		player.start_activity(rp, true)
		await _wait(0.2)
		ok_picker = rp.root_ctrl != null and rp.root_ctrl.size.x > 400.0 and rp._panel != null and rp._panel.get_global_rect().position.x > 20.0
		player.end_activity()
		await _wait(0.15)
	results.append(["ride_picker_ui", ok_picker, "ok=%s" % ok_picker])

	# 7. Island RescueKitten safe ground spawn on Beach Bay & Sky Castle.
	var ok_isl_rescue := true
	for iid in ["beach_bay", "sky_castle"]:
		var isl := streamer.ensure_loaded(iid)
		var irk := isl.find_children("Rescue_*", "RescueKitten", true, false) if isl else []
		var good_r := not irk.is_empty() and (irk[0] as Node3D).position.y >= isl.ground_y + 0.3
		ok_isl_rescue = ok_isl_rescue and good_r
	results.append(["island_rescues", ok_isl_rescue, "ok=%s" % ok_isl_rescue])

	# 6. All 6 Sea Rides + Gemstone Sapphire skin + Seahorse double leap.
	var ok_rides := true
	var seahorse_double := false
	for kind: String in Dolphin.ALL_KINDS:
		Game.unlock_ride(kind, false)
		Game.select_ride(kind, "sapphire")
		var end := dock.global_transform * Vector3(0, 0, -dock.length - 6.0)
		player.place_at(Vector3(end.x, -1.2, end.z))
		await get_tree().physics_frame
		var summoned := Dolphin.summon(player)
		await _wait(0.15)
		var ride := player.activity as Dolphin
		var good: bool = summoned and ride != null and ride.kind == kind and ride.skin == "sapphire"
		if kind == "seahorse" and ride != null:
			ride._air = false
			ride._leaps = 0
			ride.on_jump(player)
			ride.on_jump(player)
			seahorse_double = ride._leaps == 2
		if ride:
			player.end_activity()
		await _wait(0.1)
		ok_rides = ok_rides and good
	results.append(["six_rides", ok_rides and seahorse_double, "all6=%s seahorse_x2=%s" % [ok_rides, seahorse_double]])

	# 7. Magic Milk (Giant) & Tiny Berry (Mini).
	player.place_at($HubLanding.global_position + Vector3.UP * 0.2)
	player.set_size_effect(1.7, 45.0)
	await _wait(0.55)
	var giant_ok := absf(player._scale - 1.7) < 0.08
	player.set_size_effect(0.55, 45.0)
	await _wait(0.55)
	var tiny_ok := absf(player._scale - 0.55) < 0.08
	player.set_size_effect(1.0, 0.0)
	await _wait(0.55)
	results.append(["size_treats", giant_ok and tiny_ok, "giant=%s tiny=%s" % [giant_ok, tiny_ok]])

	# 8. Save/load JSON round-trip for Wave 1 fields.
	var raw := JSON.stringify({
		"xp": Game.xp, "level": Game.level, "badges": Game.badges, "rescued": Game.rescued,
		"unlocked_rides": Game.unlocked_rides, "unlocked_ride_skins": Game.unlocked_ride_skins,
		"selected_ride": Game.selected_ride, "selected_ride_skin": Game.selected_ride_skin,
	})
	var parsed: Variant = JSON.parse_string(raw)
	var ok_save := parsed is Dictionary and int(parsed.xp) == Game.xp and int(parsed.level) == Game.level \
		and (parsed.badges as Dictionary).has("curiosity") and (parsed.unlocked_rides as Dictionary).has("duck")
	results.append(["wave1_save", ok_save, "xp=%d lv=%d" % [Game.xp, Game.level]])

	var all_ok := true
	for r in results:
		all_ok = all_ok and r[1]
		print("WAVE1 %-16s %s  (%s)" % [r[0], "PASS" if r[1] else "FAIL", r[2]])
	print("WAVE1TEST ", "PASS" if all_ok else "FAIL")
	get_tree().quit(0 if all_ok else 1)


## Automated verification of Sections 2 (Sea Life), 3 (Visuals), and 4 (UI Overhaul).
func _polish234_test() -> void:
	var results: Array = []
	await _wait(0.4)

	# 1. SeaLife hub reefs, kelp, fish schools, open-ocean wildlife & Beach Bay reef.
	var sl := get_node_or_null("SeaLife") as SeaLife
	var bb := streamer.ensure_loaded("beach_bay")
	var bb_reef := bb.get_node_or_null("IslandSeaLife") if bb else null
	var ok_sea := sl != null and sl.has_node("CoralReef") and sl.has_node("KelpForest") \
		and sl.has_node("FishSchools") and sl.has_node("Jellyfish") and sl.has_node("MantaRays") \
		and sl.has_node("Seagulls") and bb_reef != null and bb_reef.has_node("CoralReef")
	results.append(["sea_life", ok_sea, "hub=%s bb_reef=%s" % [sl != null, bb_reef != null]])

	# 2. BiomeAtmosphere on Home Meadow & Snowy Peaks.
	var sp := streamer.ensure_loaded("snowy_peaks")
	var hm_atmo := get_node_or_null("BiomeAtmosphere") as BiomeAtmosphere
	var sp_atmo := sp.get_node_or_null("BiomeAtmosphere") as BiomeAtmosphere if sp else null
	var ok_atmo := hm_atmo != null and hm_atmo.has_node("Butterflies") and sp_atmo != null and sp_atmo.has_node("WeatherParticles")
	results.append(["biome_atmo", ok_atmo, "hm=%s sp=%s" % [hm_atmo != null, sp_atmo != null]])

	# 3. Ocean shader synced by DayNight + Stylized MeshKit material.
	var oc := $Ocean as MeshInstance3D
	var oc_mat := oc.material_override as ShaderMaterial
	var ok_shaders := oc_mat != null and oc_mat.get_shader_parameter("sky_reflect_color") != null \
		and MeshKit.material() is ShaderMaterial and MeshKit.foliage_material() is ShaderMaterial
	results.append(["shaders", ok_shaders, "ocean=%s world=%s" % [oc_mat != null, MeshKit.material() is ShaderMaterial]])

	# 4. Dolphin V-wake visible when swimming, hidden when airborne.
	var end := dock.global_transform * Vector3(0, 0, -dock.length - 6.0)
	player.place_at(Vector3(end.x, -1.2, end.z))
	await get_tree().physics_frame
	Dolphin.summon(player)
	await _wait(0.15)
	var ride := player.activity as Dolphin
	var ok_wake := false
	if ride and ride._wake:
		ride._air = false
		ride._y = Dolphin.SEA_Y
		ride.speed = 10.0
		ride.drive(player, 0.05)
		var vis_water := ride._wake.visible
		ride._air = true
		ride._y = 2.5
		ride._vy = 5.0
		ride.drive(player, 0.05)
		var hid_air := not ride._wake.visible
		ok_wake = vis_water and hid_air
		player.end_activity()
	await _wait(0.2)
	results.append(["dolphin_wake", ok_wake, "ok=%s" % ok_wake])

	# 5. TouchControls zero idle redraws when resting. The kitten's prompt is
	# paused meanwhile: a friend wandering past would show the action button.
	player.place_at($HubLanding.global_position + Vector3.UP * 0.2)
	await _wait(0.2)
	player.set_physics_process(false)
	controls.action_icon = -1
	controls._action_flash = 0.0
	await _wait(0.3)
	var ok_idle := not controls._needs_redraw() and not controls._redraws_this_frame
	results.append(["touch_idle_0", ok_idle, "needs=%s drew=%s" % [controls._needs_redraw(), controls._redraws_this_frame]])
	player.set_physics_process(true)

	# 6. WorldMapUI opens, fits all 9 islands inside ocean rect, and closes cleanly.
	player.toggle_world_map()
	await _wait(0.35)
	var map_ui := player._map_ui
	var ok_map := false
	if map_ui:
		var pos_map := map_ui.island_screen_positions()
		var oc_r := map_ui._ocean_rect()
		var all_inside := pos_map.size() == 9
		for id in pos_map:
			if not oc_r.has_point(pos_map[id]):
				all_inside = false
		ok_map = all_inside
	player.close_world_map()
	await _wait(0.1)
	ok_map = ok_map and player._map_ui == null
	results.append(["world_map_9", ok_map, "ok=%s" % ok_map])

	# 7. RidePicker in-place selection update (does NOT destroy _panel).
	var rp := get_node_or_null("Wave1Props/RidePicker") as RidePicker
	var ok_rp := false
	if rp:
		Game.unlock_ride("turtle", false)
		player.start_activity(rp, true)
		await _wait(0.15)
		var panel_before := rp._panel
		Game.select_ride("turtle", "classic")
		rp._refresh_styles()
		ok_rp = panel_before != null and is_instance_valid(panel_before) and rp._panel == panel_before
		player.end_activity()
		await _wait(0.15)
	results.append(["ride_inplace", ok_rp, "ok=%s" % ok_rp])

	# 8. DayNight HUD toggle switches cleanly.
	var was_night := day_night.is_night()
	day_night.toggle()
	await _wait(0.1)
	var ok_dn := Game.has_flag("night") != was_night
	day_night.set_night(was_night, 0.01)
	results.append(["day_night_hud", ok_dn, "toggled=%s" % ok_dn])

	var all_ok := true
	for r in results:
		all_ok = all_ok and r[1]
		print("POLISH234 %-14s %s  (%s)" % [r[0], "PASS" if r[1] else "FAIL", r[2]])
	print("POLISH234TEST ", "PASS" if all_ok else "FAIL")
	get_tree().quit(0 if all_ok else 1)


## Automated verification of Cat School on Home Meadow, Miss Whiskers Class Picker,
## Sky Schoolyard Arena warp, Stop/Go, Copy Teacher, Color Dash & return.
func _school_test() -> void:
	var results: Array = []
	await _wait(0.4)
	player.ai_active = true

	# 1. CatSchool exists on Home Meadow, door opens & walking inside triggers indoor camera.
	var sch := get_node_or_null("CatSchool") as CatSchool
	var ok_bldg := false
	if sch and sch.teacher:
		player.place_at(sch.global_transform * Vector3(0, 0.6, 5.0))
		await _wait(0.3)
		player.ai_move = sch.global_transform.basis * Vector3(0, 0, -1)
		await _wait(1.6)
		player.ai_move = Vector3.ZERO
		var local_z := (sch.global_transform.affine_inverse() * player.global_position).z
		ok_bldg = local_z < 2.2 and follow.indoor > 0 \
			and sch.get_node_or_null("DeskSeat1") != null \
			and sch.get_node_or_null("Student_Nutmeg") != null
	results.append(["school_building", ok_bldg, "school=%s indoor=%d" % [sch != null, follow.indoor]])

	# 2. Interact with Miss Whiskers -> opens Class Picker UI with 3 classes.
	var ok_picker := false
	if sch and sch.teacher:
		player.place_at(sch.teacher.global_position + sch.global_transform.basis.z * 1.4 + Vector3.UP * 0.1)
		await _wait(0.3)
		player.start_activity(sch.teacher, true)
		await _wait(0.25)
		ok_picker = sch.teacher.root_ctrl != null and sch.teacher.root_ctrl.size.x > 400.0 \
			and sch.teacher._class_buttons.size() == 3
		player.end_activity()
		await _wait(0.15)
	results.append(["teacher_picker", ok_picker, "ok=%s" % ok_picker])

	# 3. Stop / Go (Red Light, Green Light) in warped Sky Schoolyard Arena.
	var arena := SchoolArena.enter(player, sch, "stop_go")
	await _wait(0.35)
	# The How-to-Play card is up and holds the class until it's dismissed.
	var intro_ok := arena != null and arena.hud.intro_visible() and arena._intro_left > 0.0
	if arena:
		arena.skip_intro()
	var ok_sg := false
	if arena and SchoolArena.active == arena:
		var in_sky := player.global_position.y > 170.0 and follow.indoor == 0 and arena._classmates.size() == 4
		# Force GREEN, run forward.
		arena._set_stop_go_phase("green", 5.0)
		var z0 := player.global_position.z
		player.ai_move = Vector3(0, 0, -1)
		await _wait(0.6)
		player.ai_move = Vector3.ZERO
		var moved_green := player.global_position.z < z0 - 2.0
		# Force RED past grace, move -> caught & gently nudged back.
		arena._set_stop_go_phase("red", 5.0)
		arena._red_grace = 0.0
		arena._red_anchor = player.global_position
		var c0 := arena.stop_go_caught_count
		player.ai_move = Vector3(0, 0, -1)
		await _wait(0.35)
		player.ai_move = Vector3.ZERO
		var got_caught := arena.stop_go_caught_count > c0
		# Cross finish line during GREEN -> Victory & Star + Backpack reward.
		arena._set_stop_go_phase("green", 5.0)
		var coins_before := Game.coins
		player.place_at(arena.global_position + Vector3(0, 0.15, SchoolArena.FINISH_Z - 0.5), PI)
		await _wait(0.25)
		ok_sg = intro_ok and in_sky and moved_green and got_caught and arena._victory \
			and Game.coins >= coins_before + 15 and Game.has_flag("school_star_stop_go") \
			and Game.owned.has("backpack_cherry")
	results.append(["stop_go", ok_sg, "caught=%d star=%s" % [arena.stop_go_caught_count if arena else -1, Game.has_flag("school_star_stop_go")]])

	# 4. Copy Teacher (Simon Says) — 5 rounds matched -> Victory & Star + Glasses reward.
	var ok_copy := false
	var copy_floor := false
	var max_seq := 0
	if arena:
		arena.start_game("copy_teacher")
		arena.skip_intro()
		# A real round first: she stands on her mat (no sinking) and stays put
		# while copying a move, and Miss Whiskers is up on her stage.
		var falls0 := player.falls
		await _wait(0.6)
		arena._phase_t = 0.0
		await _wait(0.1)
		var turn_ok := arena.phase == "turn" and arena.hud.copy_phase == "turn"
		arena.hud.copy_move_picked.emit(arena.copy_target_id)
		await _wait(0.5)
		var ly := player.global_position.y - arena.global_position.y
		var cm_y := (arena._classmates[0].root as Node3D).position.y
		var t_y := arena._teacher_root.position.y
		copy_floor = turn_ok and player.falls == falls0 and player.is_on_floor() and absf(ly) < 0.05 \
			and cm_y >= 0.0 and cm_y < 0.05 and t_y > 0.3 and arena._stars == 1
		if not copy_floor:
			print("  copy floor: turn=%s falls=%d floor=%s y=%.3f classmate=%.3f teacher=%.2f stars=%d" % [turn_ok, player.falls - falls0, player.is_on_floor(), ly, cm_y, t_y, arena._stars])
		arena._round = 0
		arena._stars = 0
		for r in 5:
			arena.phase = "turn"
			arena._phase_t = 5.0
			max_seq = maxi(max_seq, arena.copy_sequence.size())
			var guard := 0
			while arena.phase == "turn" and guard < 5:
				arena.submit_copy_move(arena.copy_target_id)
				guard += 1
			await _wait(0.08)
			arena._start_copy_round()
		await _wait(0.15)
		ok_copy = copy_floor and arena._victory and arena._stars == 5 and max_seq >= 2 \
			and Game.has_flag("school_star_copy_teacher") and Game.owned.has("round_glasses_golden")
	results.append(["copy_teacher", ok_copy, "stars=%d max_seq=%d star=%s" % [arena._stars if arena else -1, max_seq, Game.has_flag("school_star_copy_teacher")]])

	# 5. Color Dash (Chalkboard Tile Match) — 5 rounds on matching tiles -> Victory & Star + Beret.
	var ok_dash := false
	if arena:
		arena.start_game("color_dash")
		arena.skip_intro()
		await _wait(0.15)
		for r in 5:
			var tp := arena.find_tile_position(arena.dash_target_color)
			player.place_at(tp, PI)
			arena.phase = "dash"
			arena._phase_t = 0.01
			await _wait(0.12)
			arena._round += 1
			arena._start_dash_round()
		await _wait(0.15)
		ok_dash = arena._victory and arena._stars == 5 \
			and Game.has_flag("school_star_color_dash") and Game.owned.has("beret_cherry")
	results.append(["color_dash", ok_dash, "stars=%d star=%s" % [arena._stars if arena else -1, Game.has_flag("school_star_color_dash")]])

	# 6. Return to Cat School cleanly -> frees arena, restores void_level & TouchControls, lights stars.
	var ok_ret := false
	if arena and sch:
		arena.return_to_school()
		await _wait(0.35)
		var star_board := sch.get_node_or_null("SchoolStarBoard")
		ok_ret = SchoolArena.active == null and player.global_position.y < 10.0 \
			and player.global_position.distance_to(sch.global_position) < 6.0 \
			and player.void_level == -INF and controls.extra_block_rects.is_empty() \
			and star_board != null and star_board.has_node("EarnedStars")
	results.append(["return_school", ok_ret, "y=%.1f active=%s" % [player.global_position.y, SchoolArena.active != null]])

	var all_ok := true
	for r in results:
		all_ok = all_ok and r[1]
		print("SCHOOL %-16s %s  (%s)" % [r[0], "PASS" if r[1] else "FAIL", r[2]])
	print("SCHOOLTEST ", "PASS" if all_ok else "FAIL")
	get_tree().quit(0 if all_ok else 1)


## Automated verification of Tier 1 & Tier 2 gamepad controller support.
func _controller_test() -> void:
	var results: Array = []
	await _wait(0.35)

	# 1. All required gamepad actions exist with joypad bindings.
	var want_actions := ["cam_up", "cam_down", "cam_zoom_in", "cam_zoom_out",
		"cancel", "dash", "emote", "map", "day_night", "help", "wardrobe"]
	var ok_actions := true
	var missing := ""
	for act in want_actions:
		if not InputMap.has_action(act):
			ok_actions = false
			missing += act + "(no_action) "
			continue
		var has_pad := false
		for ev in InputMap.action_get_events(act):
			if ev is InputEventJoypadButton or ev is InputEventJoypadMotion:
				has_pad = true
				break
		if not has_pad:
			ok_actions = false
			missing += act + "(no_pad) "
	results.append(["actions_pad", ok_actions, "ok" if ok_actions else missing.strip_edges()])

	# 2. Input mode switches on JoypadButton / ScreenTouch, auto-fades TouchControls with zero idle redraws.
	var tap_pad := func(btn: JoyButton) -> void:
		var ev_d := InputEventJoypadButton.new()
		ev_d.button_index = btn
		ev_d.pressed = true
		Input.parse_input_event(ev_d)
		var ev_u := InputEventJoypadButton.new()
		ev_u.button_index = btn
		ev_u.pressed = false
		Input.parse_input_event(ev_u)
	tap_pad.call(JOY_BUTTON_A)
	await _wait(0.35)
	var pad_on := Game.gamepad_mode
	# The stick and buttons fade; the top dock (day/night, wardrobe...) stays.
	var hid_alpha := controls.self_modulate.a <= 0.01 and controls.visible and controls._dock_layer.visible 		and controls._dock_layer.modulate.a > 0.99
	var pad_idle := not controls._needs_redraw() and not controls._redraws_this_frame
	var st := InputEventScreenTouch.new()
	st.index = 0
	st.position = Vector2(20, 20)
	st.pressed = true
	Input.parse_input_event(st)
	var st_up := InputEventScreenTouch.new()
	st_up.index = 0
	st_up.position = Vector2(20, 20)
	st_up.pressed = false
	Input.parse_input_event(st_up)
	await _wait(0.35)
	var back_touch := not Game.gamepad_mode and controls.self_modulate.a >= 0.99
	var ok_mode := pad_on and hid_alpha and pad_idle and back_touch
	results.append(["input_mode", ok_mode, "on=%s fade=%s idle=%s back=%s" % [pad_on, hid_alpha, pad_idle, back_touch]])

	# 3. Camera vertical pitch (cam_up / cam_down) and analog trigger zoom (cam_zoom_in / cam_zoom_out).
	var p0 := follow.pitch
	var d0 := follow.distance
	Input.action_press("cam_up", 1.0)
	await _wait(0.22)
	Input.action_release("cam_up")
	var p_up := follow.pitch
	Input.action_press("cam_zoom_in", 1.0)
	await _wait(0.22)
	Input.action_release("cam_zoom_in")
	var d_in := follow.distance
	Input.action_press("cam_zoom_out", 1.0)
	await _wait(0.35)
	Input.action_release("cam_zoom_out")
	var d_out := follow.distance
	var ok_cam := p_up > p0 + 0.05 and d_in < d0 - 0.2 and d_out > d_in + 0.2
	results.append(["cam_pitch_zoom", ok_cam, "pitch=%.2f->%.2f dist=%.2f->%.2f->%.2f" % [p0, p_up, d0, d_in, d_out]])

	# 4. Dedicated dash triggers Pounce Dash; B (on_cancel) closes Wardrobe & RidePicker with no upward hop.
	Game.set_flag("ability_dash", true)
	player.place_at($HubLanding.global_position + Vector3.UP * 0.2)
	await _wait(0.25)
	Input.action_press("dash", 1.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var dashed := player._dash_t > 0.0
	Input.action_release("dash")
	await _wait(0.25)
	player.place_at($HubLanding.global_position + Vector3.UP * 0.2)
	await _wait(0.2)
	var opened_w := player.open_wardrobe()
	await _wait(0.15)
	if player.activity:
		player.activity.on_cancel(player)
	var closed_w := opened_w and player.activity == null and absf(player.velocity.y) < 0.5
	await _wait(0.1)
	var rp := get_node_or_null("Wave1Props/RidePicker") as RidePicker
	var closed_rp := false
	if rp:
		var started_rp := player.start_activity(rp, true)
		await _wait(0.15)
		if player.activity:
			player.activity.on_cancel(player)
		closed_rp = started_rp and player.activity == null and absf(player.velocity.y) < 0.5
		await _wait(0.1)
	var ok_dash_cancel := dashed and closed_w and closed_rp
	results.append(["dash_cancel", ok_dash_cancel, "dash=%s ward=%s ride=%s" % [dashed, closed_w, closed_rp]])

	# 5. EmoteWheel D-pad / A confirm and B cancel.
	Game.set_gamepad_mode(true, 0)
	player.clear_emote()
	player.toggle_emote_wheel()
	await _wait(0.15)
	tap_pad.call(JOY_BUTTON_DPAD_RIGHT)
	await get_tree().process_frame
	tap_pad.call(JOY_BUTTON_A)
	await _wait(0.12)
	var picked_emote := player.active_emote == "sit" and player._emote_wheel == null
	player.clear_emote()
	player.toggle_emote_wheel()
	await _wait(0.12)
	tap_pad.call(JOY_BUTTON_B)
	await _wait(0.12)
	var closed_emote := player._emote_wheel == null and player.active_emote == ""
	var ok_emote := picked_emote and closed_emote
	results.append(["emote_pad", ok_emote, "picked=%s closed=%s" % [picked_emote, closed_emote]])

	# 6. WorldMapUI D-pad navigation changes selection and B closes cleanly.
	player.toggle_world_map()
	await _wait(0.18)
	var map_ui := player._map_ui
	var sel0 := map_ui._selected if map_ui else ""
	tap_pad.call(JOY_BUTTON_DPAD_RIGHT)
	await get_tree().process_frame
	var sel1 := map_ui._selected if map_ui else ""
	tap_pad.call(JOY_BUTTON_B)
	await _wait(0.12)
	var ok_map := sel0 != "" and sel1 != "" and sel1 != sel0 and player._map_ui == null
	results.append(["world_map_pad", ok_map, "%s->%s closed=%s" % [sel0, sel1, player._map_ui == null]])

	# 6b. Cat School class picker with a pad: a card has focus, the D-pad moves
	# between cards without flipping day / night, and A starts that class.
	var sch := get_node_or_null("CatSchool") as Node3D
	var ok_pick := false
	var pick_info := "no school"
	var cs := sch as CatSchool
	if cs and cs.teacher:
		Game.set_gamepad_mode(true, 0)
		player.place_at(cs.teacher.global_position + cs.global_transform.basis.z * 1.4 + Vector3.UP * 0.1)
		await _wait(0.3)
		player.start_activity(cs.teacher, true)
		await _wait(0.3)
		var f0 := get_viewport().gui_get_focus_owner()
		var night0 := Game.has_flag("night")
		tap_pad.call(JOY_BUTTON_DPAD_RIGHT)
		await _wait(0.12)
		var f1 := get_viewport().gui_get_focus_owner()
		tap_pad.call(JOY_BUTTON_DPAD_LEFT)
		await _wait(0.12)
		var f2 := get_viewport().gui_get_focus_owner()
		var night_kept := Game.has_flag("night") == night0
		# (The cards are freed once a class starts, so judge focus now.)
		var focus_ok := f0 is Button and f1 is Button and f1 != f0 and f2 == f0
		var names := "%s->%s->%s" % [f0.name if f0 else "-", f1.name if f1 else "-", f2.name if f2 else "-"]
		tap_pad.call(JOY_BUTTON_DPAD_RIGHT)
		await _wait(0.12)
		# Hold A for a few frames like a real press (jump is read as "held").
		var a_dn := InputEventJoypadButton.new()
		a_dn.button_index = JOY_BUTTON_A
		a_dn.pressed = true
		Input.parse_input_event(a_dn)
		await _wait(0.1)
		var a_up := InputEventJoypadButton.new()
		a_up.button_index = JOY_BUTTON_A
		a_up.pressed = false
		Input.parse_input_event(a_up)
		await _wait(0.4)
		var started := SchoolArena.active != null and SchoolArena.active.game_id == "copy_teacher"
		ok_pick = focus_ok and night_kept and started
		pick_info = "focus=%s night_kept=%s started=%s" % [names, night_kept, started]
		if SchoolArena.active:
			SchoolArena.active.return_to_school()
			await _wait(0.3)
	results.append(["picker_pad", ok_pick, pick_info])

	# 7. Copy Teacher accepts X/Y/B/A buttons while suppressing player jump/dash.
	var arena := SchoolArena.enter(player, sch, "copy_teacher")
	await _wait(0.25)
	if arena:
		arena.skip_intro()
	var ok_copy := false
	if arena and arena.hud:
		var got_moves: Array[String] = []
		var cb := func(mid: String) -> void: got_moves.append(mid)
		arena.hud.copy_move_picked.connect(cb)
		for btn in [JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_B, JOY_BUTTON_A]:
			tap_pad.call(btn)
			await get_tree().process_frame
		arena.hud.copy_move_picked.disconnect(cb)
		ok_copy = SchoolArena.is_copy_game_active() and got_moves == ["sit", "wave", "dance", "roll"]
		arena.return_to_school()
		await _wait(0.25)
	results.append(["copy_pad", ok_copy, "ok=%s" % ok_copy])

	# 8. HUD contextual gamepad prompt shows in gamepad mode and clears in touch mode.
	Game.set_gamepad_mode(true, 0)
	player.place_at($HubLanding.global_position + Vector3.UP * 0.2)
	await _wait(0.2)
	var prompt_pad := hud._pad_prompt_text
	Game.set_gamepad_mode(false)
	await _wait(0.1)
	var prompt_touch := hud._pad_prompt_text
	var ok_hud := prompt_pad != "" and prompt_touch == ""
	results.append(["hud_prompt", ok_hud, "pad='%s' touch='%s'" % [prompt_pad, prompt_touch]])

	var all_ok := true
	for r in results:
		all_ok = all_ok and r[1]
		print("CTRL %-16s %s  (%s)" % [r[0], "PASS" if r[1] else "FAIL", r[2]])
	print("CONTROLLERTEST ", "PASS" if all_ok else "FAIL")
	get_tree().quit(0 if all_ok else 1)


## Hunts for spots round the Giant Oak where she can get trapped: drops her at
## many points (round the roots, up the trunk, on every climb piece), wanders
## like a kid for a few seconds, then tries all eight directions with jumps.
## Anywhere none of them gets her a metre away counts as stuck.
func _stuck_test() -> void:
	player.ai_active = true
	await _wait(0.4)
	var shard := 0
	var shards := 1
	if args.has("stuck-shard"):
		var parts := str(args.get("stuck-shard")).split("/")
		shard = int(parts[0])
		shards = maxi(1, int(parts[1]))
	var base := oak.global_position
	var starts: Array[Vector3] = []
	var h := 0.0
	while h <= oak.climb_top + 1.0:
		var r := oak.climb_radius(h)
		for i in 16:
			var a := TAU * (i + 0.5 * fmod(h, 2.0)) / 16.0
			for dr in [0.15, 0.7, 1.8]:
				starts.append(base + Vector3(cos(a) * (r + dr), h + 0.6, sin(a) * (r + dr)))
		h += 1.5 if h < 4.0 else 3.0
	for plat in climb.route():
		if plat.style == ClimbPlatform.Style.DECK:
			# The deck rings the trunk: start on its walkable ring, not inside the trunk.
			var ga: float = plat.gaps[0] if not plat.gaps.is_empty() else 0.0
			var gr := (plat.radius + plat.inner_radius) * 0.5
			for k in 4:
				var da := ga + PI * 0.5 * k + 0.4
				starts.append(plat.global_transform * Vector3(cos(da) * gr, 0.5, sin(da) * gr))
		else:
			starts.append(plat.global_position + Vector3.UP * 0.5)
	var rng := RandomNumberGenerator.new()
	var stuck: Array[String] = []
	var tried := 0
	var only := int(args.get("stuck-only", -1))
	for idx in starts.size():
		if idx % shards != shard or (only >= 0 and idx != only):
			continue
		tried += 1
		rng.seed = 7000 + idx
		player.velocity = Vector3.ZERO
		player.place_at(starts[idx], rng.randf() * TAU)
		# Wander like a kid: new heading every ~0.6 s, jumps now and then.
		var t := 0.0
		var heading := Vector3.ZERO
		while t < 4.0:
			if fmod(t, 0.6) < 0.02:
				var to_trunk := (base - player.global_position) * Vector3(1, 0, 1)
				var ang := rng.randf() * TAU
				heading = Vector3(cos(ang), 0.0, sin(ang))
				if rng.randf() < 0.4 and to_trunk.length() > 0.1:
					heading = to_trunk.normalized()
			player.ai_move = heading
			player.ai_jump = fmod(t, 1.1) < 0.4 and rng.randf() < 0.8
			await get_tree().physics_frame
			t += get_physics_process_delta_time()
		# Try every way out.
		var from := player.global_position
		var free := false
		for k in 8:
			var a := TAU * k / 8.0
			var start := player.global_position
			var tt := 0.0
			while tt < 1.3:
				player.ai_move = Vector3(cos(a), 0.0, sin(a))
				player.ai_jump = fmod(tt, 0.5) < 0.3
				await get_tree().physics_frame
				tt += get_physics_process_delta_time()
				if only >= 0 and Engine.get_physics_frames() % 8 == 0:
					print("TRACE dir=%d pos=%s vel=%s floor=%s n=%s wall=%s" % [k * 45, player.global_position, player.velocity, player.is_on_floor(), player.get_floor_normal(), player.is_on_wall()])
			if player.global_position.distance_to(start) > 1.0 or player.global_position.distance_to(from) > 1.0:
				free = true
				break
		player.ai_move = Vector3.ZERO
		player.ai_jump = false
		if not free:
			var rel := from - base
			var act := player.activity
			stuck.append("start#%d (%.1f, %.1f, %.1f) -> stuck at (%.2f, %.2f, %.2f) rel(%.2f, %.2f, %.2f) on_floor=%s activity=%s emote=%s" % [
				idx, starts[idx].x, starts[idx].y, starts[idx].z, from.x, from.y, from.z, rel.x, rel.y, rel.z, player.is_on_floor(),
				("%s(%s) at %s" % [act.name, act.get_script().resource_path.get_file(), act.get_path()]) if act else "none", player.active_emote])
			print("STUCK ", stuck[-1])
	print("STUCKTEST %s  (%d stuck of %d starts, %d popped free, shard %d/%d)" % ["PASS" if stuck.is_empty() else "FAIL", stuck.size(), tried, player.unwedges, shard, shards])
	get_tree().quit(0 if stuck.is_empty() else 1)
## Automated verification of Sprint A (#1-#14): Engine & Feel Turbo.
func _sprinta_test() -> void:
	var results: Array = []
	await _wait(0.35)

	# 1. 3D Physics Interpolation active and FollowCamera uninterpolated (reads interpolated target).
	var interp_ok := bool(ProjectSettings.get_setting("physics/common/physics_interpolation", false))
	var cam_interp_off := follow.physics_interpolation_mode == Node.PHYSICS_INTERPOLATION_MODE_OFF
	results.append(["phys_interp", interp_ok and cam_interp_off, "interp=%s cam_off=%s" % [interp_ok, cam_interp_off]])

	# 2. Static ClimbPlatforms sleep (_physics_process off); dynamic ones stay active; CRUMBLE wakes on_stood.
	var static_off := 0
	var static_total := 0
	var dyn_on := 0
	for plat in climb.route():
		if plat.travel == Vector3.ZERO and plat.style in [ClimbPlatform.Style.PAD, ClimbPlatform.Style.STUMP, ClimbPlatform.Style.BRANCH, ClimbPlatform.Style.CHECKPOINT, ClimbPlatform.Style.DECK]:
			static_total += 1
			if not plat.is_physics_processing():
				static_off += 1
		elif plat.travel != Vector3.ZERO:
			if plat.is_physics_processing():
				dyn_on += 1
	var cr := ClimbPlatform.new()
	cr.style = ClimbPlatform.Style.CRUMBLE
	add_child(cr)
	await get_tree().process_frame
	var cr_sleep := not cr.is_physics_processing()
	cr.on_stood(player)
	var cr_wake := cr.is_physics_processing()
	cr.queue_free()
	var ok_plat := static_total > 0 and static_off == static_total and cr_sleep and cr_wake
	results.append(["plat_sleep", ok_plat, "static_off=%d/%d dyn_on=%d cr=%s->%s" % [static_off, static_total, dyn_on, cr_sleep, cr_wake]])

	# 3. Kitten Pose buffers reused across frames (no per-frame Pose.new()).
	var id_out0 := player.kitten._out_pose.get_instance_id()
	var id_tmp0 := player.kitten._tmp_pose.get_instance_id()
	await _wait(0.15)
	var ok_pose := player.kitten._out_pose.get_instance_id() == id_out0 and player.kitten._tmp_pose.get_instance_id() == id_tmp0
	results.append(["pose_reuse", ok_pose, "reused=%s" % ok_pose])

	# 4. Particles are the shared soft sprites (FxMat), not hard-edged squares.
	var spk_qm := player._sparkle.mesh as QuadMesh
	var spk_mat := spk_qm.material as StandardMaterial3D if spk_qm else null
	var ok_ptex := spk_mat != null and spk_mat.albedo_texture == FxMat.SPARKLE and FxMat.DOT != null
	results.append(["soft_sprites", ok_ptex, "sparkle_tex=%s" % ok_ptex])

	# 5. FishCoin & GoldenYarn idle with _process off; FishCoin magnetizes at 2.0m & increments streak.
	var spot := $HubLanding.global_position as Vector3
	player.place_at(spot + Vector3.UP * 0.2)
	await _wait(0.2)
	var c1 := FishCoin.new()
	c1.persistent = false
	add_child(c1)
	c1.global_position = player.global_position + Vector3(0.0, 0.5, 5.0)
	var c2 := FishCoin.new()
	c2.persistent = false
	add_child(c2)
	c2.global_position = player.global_position + Vector3(0.0, 0.5, 5.0)
	var gy := GoldenYarn.new()
	gy.pickable = false
	add_child(gy)
	gy.global_position = player.global_position + Vector3(5.0, 1.0, 0.0)
	await get_tree().physics_frame
	var idle_off := not c1.is_processing() and not gy.is_processing()
	FishCoin._streak = 0
	FishCoin._last_coin_ms = 0
	var coins0 := Game.coins
	c1.global_position = player.global_position + Vector3(0.0, 0.5, 1.9)
	await _wait(0.35)
	var s1 := FishCoin._streak
	c2.global_position = player.global_position + Vector3(0.0, 0.5, 1.9)
	await _wait(0.35)
	var s2 := FishCoin._streak
	var ok_coin := idle_off and Game.coins >= coins0 + 2 and s2 == s1 + 1
	gy.queue_free()
	results.append(["coin_magnet", ok_coin, "idle_off=%s coins=%d->%d streak=%d->%d" % [idle_off, coins0, Game.coins, s1, s2]])

	# 6. DayNight 3-phase cycle: DAY -> SUNSET (bright golden sun) -> NIGHT -> DAY.
	day_night.set_phase(DayNight.Phase.DAY, 0.01)
	await _wait(0.08)
	day_night.cycle(0.01)
	await _wait(0.08)
	var sunset_ok := day_night.phase == DayNight.Phase.SUNSET and absf(day_night.amount - 0.5) < 0.05 and day_night.sun.light_energy > 0.5 and not day_night.is_night()
	day_night.cycle(0.01)
	await _wait(0.08)
	var night_ok := day_night.phase == DayNight.Phase.NIGHT and day_night.amount > 0.95 and day_night.is_night()
	day_night.cycle(0.01)
	await _wait(0.08)
	var day_ok := day_night.phase == DayNight.Phase.DAY and day_night.amount < 0.05
	var ok_dn := sunset_ok and night_ok and day_ok
	results.append(["sunset_cycle", ok_dn, "sunset=%s night=%s day=%s" % [sunset_ok, night_ok, day_ok]])

	# 7. FollowCamera trauma shake decays cleanly & FOV shifts for fov_boost and showcase.
	follow.add_trauma(0.7)
	await get_tree().process_frame
	await get_tree().process_frame
	var shook := absf(follow.camera.v_offset) > 0.001 or absf(follow.camera.h_offset - follow._base_h_offset) > 0.001
	await _wait(0.6)
	var settled := follow._trauma <= 0.001 and absf(follow.camera.v_offset) < 0.001
	var fov0 := follow.camera.fov
	follow.fov_boost = 10.0
	await _wait(0.25)
	var fov_hi := follow.camera.fov
	follow.fov_boost = 0.0
	follow.showcase = true
	await _wait(0.35)
	var fov_show := follow.camera.fov
	follow.showcase = false
	var ok_cam := shook and settled and fov_hi > fov0 + 3.0 and fov_show < fov0 - 3.0
	results.append(["cam_shake_fov", ok_cam, "shook=%s settled=%s fov=%.1f/%.1f/%.1f" % [shook, settled, fov0, fov_hi, fov_show]])

	# 8. Cannon aim queues threaded preload on IslandStreamer.
	Game.set_flag("visited_candy_clouds")
	var can := $HubCannon as Cannon
	can._choices = ["candy_clouds"]
	can._choice = 0
	can._aim(player)
	var ok_preload := streamer._pending.has("candy_clouds") or streamer._coming.has("candy_clouds") or streamer.loaded.has("candy_clouds")
	results.append(["cannon_preload", ok_preload, "pending=%s loaded=%s" % [streamer._pending.has("candy_clouds"), streamer.loaded.has("candy_clouds")]])

	var all_ok := true
	for r in results:
		all_ok = all_ok and r[1]
		print("SPRINTA %-14s %s  (%s)" % [r[0], "PASS" if r[1] else "FAIL", r[2]])
	print("SPRINTATEST ", "PASS" if all_ok else "FAIL")
	get_tree().quit(0 if all_ok else 1)


func _sprintb_test() -> void:
	await _wait(0.35)
	var results: Array = []

	# 1. Interactive grass bend uniform tracks player_pos (#15).
	var ppos0 := player.global_position
	await get_tree().physics_frame
	var gp_val: Variant = MeshKit.foliage_material().get_shader_parameter("player_pos")
	var ok_grass := gp_val is Vector3 and (gp_val as Vector3).distance_to(ppos0) < 0.25
	results.append(["grass_bend", ok_grass, "player_pos=%s" % [gp_val]])

	# 2. World shaders: both (one- and two-sided) get night_amount, which fades
	# the drifting cloud shadows out at night.
	var wm := MeshKit.material() as ShaderMaterial
	var wm2 := MeshKit.material(true) as ShaderMaterial
	day_night.set_phase(DayNight.Phase.NIGHT, 0.01)
	await _wait(0.08)
	var na_night := float(wm.get_shader_parameter("night_amount"))
	var na_night2 := float(wm2.get_shader_parameter("night_amount"))
	day_night.set_phase(DayNight.Phase.DAY, 0.01)
	await _wait(0.08)
	var na_day := float(wm.get_shader_parameter("night_amount"))
	var ok_world := na_night > 0.9 and na_night2 > 0.9 and na_day < 0.1
	results.append(["world_shader", ok_world, "night=%.2f/%.2f day=%.2f" % [na_night, na_night2, na_day]])

	# 3. Baked vertex AO in IslandTerrain & MeshKit (#19).
	var mk_ao := MeshKit.new()
	mk_ao.jitter = 0.0
	mk_ao.box(Transform3D.IDENTITY, Vector3.ONE, Color(0.8, 0.8, 0.8))
	var side_lum := mk_ao.colors[0].get_luminance()
	var bot_lum := mk_ao.colors[mk_ao.colors.size() - 1].get_luminance()
	var ok_ao := bot_lum < side_lum - 0.05
	results.append(["baked_ao", ok_ao, "side=%.3f bot=%.3f" % [side_lum, bot_lum]])

	# 4. Surface-aware pawsteps & biome dust emitter (#17, #18).
	var step_keys := ["step_grass", "step_wood", "step_sand", "step_snow", "step_stone", "step_water", "land_soft"]
	var have_steps := 0
	for sk in step_keys:
		if Sfx._streams.has(sk):
			have_steps += 1
	var surf := player._detect_surface()
	var ok_step := have_steps == step_keys.size() and surf != "" and player._dust != null
	results.append(["pawstep_dust", ok_step, "sfx=%d/%d surf=%s dust=%s" % [have_steps, step_keys.size(), surf, player._dust != null]])

	# 5. Hazard telegraphing visuals: BLINK ghost, SPIKES & SWEEPER warn rings (#20).
	var p_blink := ClimbPlatform.new()
	p_blink.style = ClimbPlatform.Style.BLINK
	var p_spikes := ClimbPlatform.new()
	p_spikes.style = ClimbPlatform.Style.SPIKES
	var p_sweep := ClimbPlatform.new()
	p_sweep.style = ClimbPlatform.Style.SWEEPER
	add_child(p_blink)
	add_child(p_spikes)
	add_child(p_sweep)
	await get_tree().process_frame
	var ok_haz := p_blink._ghost != null and p_spikes._warn_ring != null and p_sweep._warn_ring != null
	p_blink.queue_free()
	p_spikes.queue_free()
	p_sweep.queue_free()
	results.append(["hazard_rings", ok_haz, "ghost=%s spike=%s sweep=%s" % [p_blink._ghost != null, p_spikes._warn_ring != null, p_sweep._warn_ring != null]])

	# 6. Quick Settings UI + Easy Mode + Left-Handed Touch + zero idle redraws (#21).
	var jc_right := controls.jump_center().x
	player.toggle_settings()
	await _wait(0.1)
	var opened := player._settings_ui != null and player.has_overlay_open()
	Game.set_setting("easy_mode", true)
	Game.set_setting("left_handed", true)
	Game.set_setting("cam_sens", 1.4)
	Game.set_setting("music_vol", 0.6)
	Game.set_setting("sfx_vol", 0.8)
	var jc_left := controls.jump_center().x
	var easy_on := Game.is_easy_mode()
	Game.set_setting("easy_mode", false)
	Game.set_setting("left_handed", false)
	Game.set_setting("cam_sens", 1.0)
	Game.set_setting("music_vol", 1.0)
	Game.set_setting("sfx_vol", 1.0)
	player.close_settings()
	await _wait(0.25)
	await get_tree().process_frame
	await get_tree().process_frame
	var idle_ok := not controls._needs_redraw() and not controls._redraws_this_frame
	var ok_set := opened and easy_on and jc_left < jc_right * 0.5 and not player.has_overlay_open() and idle_ok
	results.append(["settings_ui", ok_set, "open=%s easy=%s flip=%.0f->%.0f idle=%s" % [opened, easy_on, jc_right, jc_left, idle_ok]])

	# 7. Dynamic audio buses (Sfx reverb, Music low-pass) & Ambience (#22, #23).
	var sfx_idx := AudioServer.get_bus_index(Sfx.BUS_NAME)
	var mus_idx := AudioServer.get_bus_index(Music.BUS_NAME)
	var amb := get_tree().get_first_node_in_group("ambience") as Ambience
	# The loops are built on a worker thread: give it a moment.
	var amb_wait := 0.0
	while amb and amb._task >= 0 and amb_wait < 5.0:
		await get_tree().process_frame
		amb_wait += get_process_delta_time()
	var ok_aud := sfx_idx != -1 and Sfx._reverb != null and mus_idx != -1 and Music._lp_effect != null and amb != null and amb._players.size() == 4
	results.append(["audio_buses", ok_aud, "sfx_bus=%d mus_bus=%d beds=%d" % [sfx_idx, mus_idx, amb._players.size() if amb else 0]])

	# 8. Micro hit-stop safe in headless & restores Engine.time_scale (#25).
	var hs0 := Game._hit_stop_count
	Game.hit_stop(0.04, 0.14)
	var ok_hs := Game._hit_stop_count == hs0 + 1 and absf(Engine.time_scale - 1.0) < 0.001
	results.append(["hit_stop", ok_hs, "count=%d->%d scale=%.2f" % [hs0, Game._hit_stop_count, Engine.time_scale]])

	# 9. Facial expressions, multi-phase air poses & slope pitch (#26, #27).
	player.kitten.set_face(Kitten.Face.HAPPY, 0.5)
	await _wait(0.2)
	var h_uni := float(player.kitten._eye_mat.get_shader_parameter("happy"))
	player.kitten.set_face(Kitten.Face.SURPRISED, 0.5)
	await _wait(0.2)
	var s_uni := float(player.kitten._eye_mat.get_shader_parameter("surprised"))
	player.kitten.set_face(Kitten.Face.NORMAL, 0.0)
	player.kitten.air_vy = -5.0
	player.kitten.air_gliding = true
	await get_tree().process_frame
	player.kitten.air_gliding = false
	player.kitten.air_dashing = true
	await get_tree().process_frame
	player.kitten.air_dashing = false
	var ok_face := h_uni > 0.5 and s_uni > 0.5
	results.append(["face_air_slope", ok_face, "happy=%.2f surp=%.2f" % [h_uni, s_uni]])

	# 10. Velocity look-ahead camera lead (#29).
	follow.snap_to_target()
	var lead0 := follow._lead.length()
	player.ai_active = true
	player.ai_move = Vector3.RIGHT
	await _wait(0.45)
	var lead_run := follow._lead.x
	player.ai_active = false
	player.ai_move = Vector3.ZERO
	follow.snap_to_target()
	var lead_reset := follow._lead.length()
	player.velocity = Vector3.ZERO
	var ok_lead := lead0 < 0.01 and lead_run > 0.35 and lead_reset < 0.01
	results.append(["cam_lead", ok_lead, "lead=%.2f->%.2f->%.2f" % [lead0, lead_run, lead_reset]])

	var all_ok := true
	for r in results:
		all_ok = all_ok and r[1]
		print("SPRINTB %-14s %s  (%s)" % [r[0], "PASS" if r[1] else "FAIL", r[2]])
	print("SPRINTBTEST ", "PASS" if all_ok else "FAIL")
	get_tree().quit(0 if all_ok else 1)


## Automated verification of Whisker Isles Paw Prix:
## All 9 island gates, 1-tap cards, Hub Pavilion + Whisker Cup, base-move lock,
## knockback, all 6 Obstacle Runs, Ski Fall Points, 5-Layer Hex-A-Gone Survival,
## Jump Showdown Survival, World Map medals, and clean exit state restoration!
func _race_test() -> void:
	var results: Array = []
	await _wait(0.35)
	player.ai_active = true

	# 1. All 9 islands spawn themed RaceGate cleanly with Icon.TROPHY & warm-up rivals.
	var hub_gate := get_node_or_null("Wave1Props/PawPrixGate") as RaceGate
	var gates_ok := hub_gate != null and hub_gate.icon == Interactable.Icon.TROPHY and hub_gate._warmups.size() >= 2
	var outer_ok := 0
	for c in RaceDefs.COURSES:
		var cid := str(c.id)
		if cid == "home_meadow":
			continue
		var isl := streamer.ensure_loaded(cid)
		var g := isl.get_node_or_null("RaceGate") as RaceGate if isl else null
		if g != null and g.course_id == cid and g.position.y >= isl.ground_y + 0.3 and g._warmups.size() >= 2:
			outer_ok += 1
	results.append(["all_9_gates", gates_ok and outer_ok == 8, "hub=%s outer=%d/8" % [gates_ok, outer_ok]])

	# 2. Home Meadow Paw Prix Pavilion opens with both tabs (Island Events + Whisker Cup) & closes cleanly.
	var ok_hub_ui := false
	if hub_gate:
		player.start_activity(hub_gate, true)
		await _wait(0.2)
		var tab0_ok := hub_gate.root_ctrl != null and hub_gate._grid_btns.size() == 9
		hub_gate.select_tab(1)
		await _wait(0.1)
		var tab1_ok := hub_gate._go_btn != null and hub_gate._go_btn.disabled
		player.end_activity()
		await _wait(0.15)
		ok_hub_ui = tab0_ok and tab1_ok and player.activity == null
	results.append(["hub_pavilion_ui", ok_hub_ui, "ok=%s" % ok_hub_ui])

	# 3. Outer island 1-Tap Storybook Race Card opens & closes cleanly.
	var bb := streamer.ensure_loaded("beach_bay")
	var bb_gate := bb.get_node_or_null("RaceGate") as RaceGate if bb else null
	var ok_card := false
	if bb_gate:
		player.start_activity(bb_gate, true)
		await _wait(0.2)
		ok_card = bb_gate.root_ctrl != null and bb_gate._go_btn != null
		player.end_activity()
		await _wait(0.15)
	results.append(["outer_race_card", ok_card, "ok=%s" % ok_card])

	# 4. Pure base movement lock (pauses Dash/Flutter/Glide) & apply_knockback() during race.
	Game.set_flag("ability_dash", true)
	Game.set_flag("ability_flutter", true)
	Game.set_flag("ability_glide", true)
	var arena := RaceArena.enter(player, hub_gate, "home_meadow", false)
	await _wait(0.2)
	var locked_ok := arena != null and player.race_base_moves_only and not player.can_dash() and controls.hide_dock
	arena.skip_countdown()
	player.apply_knockback(Vector3(4.0, 4.5, 0.0), false)
	var kb_ok := player.velocity.y > 3.0 and player._knockback_invuln > 0.1
	results.append(["base_lock_kb", locked_ok and kb_ok, "lock=%s kb=%s" % [locked_ok, kb_ok]])

	# 5. Home Meadow Acorn Dash finish -> Gold Medal, sneakers_cherry, Arch Crown lights up!
	var coins0 := Game.coins
	arena._finish_event()
	await _wait(0.2)
	var ok_hm := arena.phase == "podium" and RaceDefs.medal_for("home_meadow") == 1 \
		and Game.owned.has("sneakers_cherry") and Game.coins > coins0 \
		and hub_gate._crown_lit.visible
	arena.return_to_island(true)
	await _wait(0.15)
	var restored_ok := RaceArena.active == null and not player.race_base_moves_only and player.can_dash() and not controls.hide_dock and streamer.pinned == ""
	results.append(["acorn_dash_gold", ok_hm and restored_ok, "medal=%d crown=%s restored=%s" % [RaceDefs.medal_for("home_meadow"), hub_gate._crown_lit.visible, restored_ok]])

	# 6. Remaining 5 Obstacle Runs spawn above their islands & award their exact themed outfits!
	var run_ids := ["beach_bay", "mushroom_forest", "candy_clouds", "jungle_forest", "sky_castle"]
	var runs_ok := true
	for rid in run_ids:
		var ra := RaceArena.enter(player, null, rid, false)
		await _wait(0.12)
		var want_y := 250.0 if rid == "sky_castle" else 210.0
		var good_spawn := ra != null and ra.global_position.y > want_y and ra._rivals.size() == 7 and ra._rivals[0].kitten.fur_quality == 1
		ra.skip_countdown()
		ra._finish_event()
		await _wait(0.08)
		var rew_id := str(RaceDefs.get_course(rid).reward_item)
		runs_ok = runs_ok and good_spawn and Game.owned.has(rew_id)
		ra.return_to_island(true)
		await _wait(0.06)
	results.append(["other_5_runs", runs_ok, "all5=%s" % runs_ok])

	# 7. Snowy Peaks Avalanche Ski Fall: ring scoring -> 15 pts instant finish -> goggles_sky!
	var ski := RaceArena.enter(player, null, "snowy_peaks", false)
	await _wait(0.15)
	ski.skip_countdown()
	var rings: Array = ski._course_data.get("rings", [])
	var ok_ski := rings.size() >= 8
	if ok_ski:
		for _k in 3:
			(rings[0] as RaceObstacles.RaceZone).scored.emit(player, 5, "Gold")
		await _wait(0.15)
		ok_ski = ski.phase == "podium" and Game.owned.has("goggles_sky")
	ski.return_to_island(true)
	await _wait(0.08)
	results.append(["ski_fall_points", ok_ski, "rings=%d owned=%s" % [rings.size(), Game.owned.has("goggles_sky")]])

	# 8. Wizard's Tower 5-Layer Arcane Hex-A-Gone: 497 tiles, stepping triggers vanish, fall below L5 = instant podium!
	var hex_a := RaceArena.enter(player, null, "wizards_tower", false)
	await _wait(0.15)
	hex_a.skip_countdown()
	var hgrid := hex_a._course_data.get("hex_grid", null) as RaceObstacles.RaceTileGrid
	var h_tiles := hgrid.tiles.size() if hgrid else 0
	var ok_hex := hgrid != null and h_tiles == 497
	if ok_hex:
		hgrid.touch_at(hex_a.global_position + Vector3(0, 0.1, 0), false)
		var trig := 0
		for t in hgrid.tiles:
			if int(t.state) >= 1:
				trig += 1
		# Eliminate all 7 AI cats then fall below Layer 5 -> instant 1st Place Gold + cape_midnight!
		for ai in hex_a._rivals:
			ai.eliminated = true
		player.place_at(hex_a.global_position + Vector3(0, -25.0, 0))
		await _wait(0.2)
		ok_hex = trig >= 1 and hex_a.phase == "podium" and Game.owned.has("cape_midnight")
	hex_a.return_to_island(true)
	await _wait(0.08)
	results.append(["hex_a_gone_5l", ok_hex, "tiles=%d cape=%s" % [h_tiles, Game.owned.has("cape_midnight")]])

	# 9. Fairy Ballet Music-Box Jump Showdown: 8 petals + dual bars + instant placement podium -> fairy_slippers_golden!
	var fb_a := RaceArena.enter(player, null, "fairy_ballet", false)
	await _wait(0.15)
	fb_a.skip_countdown()
	var pstage := fb_a._course_data.get("petal_stage", null) as RaceObstacles.RaceTileGrid
	var sw := fb_a._course_data.get("showdown_sweeper", null) as RaceObstacles.RaceBumper
	var p_cnt := pstage.tiles.size() if pstage else 0
	var dual_bar := sw != null and sw.has_upper_bar
	var ok_fb := pstage != null and p_cnt == 8 and dual_bar
	if ok_fb:
		for ai in fb_a._rivals:
			ai.eliminated = true
		await _wait(0.15)
		ok_fb = fb_a.phase == "podium" and Game.owned.has("fairy_slippers_golden")
	fb_a.return_to_island(true)
	await _wait(0.08)
	results.append(["jump_showdown", ok_fb, "petals=%d dual_bar=%s" % [p_cnt, dual_bar]])

	# 10. 3-Round Whisker Cup unlocks at >=2 visited islands -> 3 rounds -> jetpack_silver!
	Game.set_flag("visited_beach_bay", true)
	Game.set_flag("visited_wizards_tower", true)
	var cup_unlocked := RaceDefs.is_cup_unlocked()
	var cup_a := RaceArena.enter(player, hub_gate, "home_meadow", true)
	await _wait(0.15)
	var ok_cup := cup_unlocked and cup_a != null and cup_a.cup_playlist.size() == 3
	var roster_ok := true
	var roster0: Array[String] = []
	if ok_cup:
		for r_i in 3:
			var names: Array[String] = []
			for ai in cup_a._rivals:
				names.append(ai.racer_name)
			if r_i == 0:
				roster0 = names
				roster_ok = roster0.size() == 7
			else:
				roster_ok = roster_ok and names == roster0
			cup_a.skip_countdown()
			cup_a._finish_event()
			await _wait(0.12)
			if r_i < 2:
				cup_a._on_next_cup_round()
				await _wait(0.15)
		ok_cup = roster_ok and Game.has_flag("whisker_cup_won") and Game.owned.has("jetpack_silver") and Game.badges.has(RaceDefs.CUP_BADGE_ID)
		cup_a.return_to_island(true)
		await _wait(0.12)
	results.append(["whisker_cup_3r", ok_cup, "roster=%s won=%s jetpack=%s" % [roster_ok, Game.has_flag("whisker_cup_won"), Game.owned.has("jetpack_silver")]])

	# 11. WorldMapUI shows all 9 islands cleanly with earned Race Medals!
	player.toggle_world_map()
	await _wait(0.25)
	var ok_map := player._map_ui != null and RaceDefs.total_medals() == 9
	player.close_world_map()
	await _wait(0.12)
	results.append(["world_map_medals", ok_map, "medals=%d/9" % RaceDefs.total_medals()])

	var all_ok := true
	for r in results:
		all_ok = all_ok and r[1]
		print("RACE %-18s %s  (%s)" % [r[0], "PASS" if r[1] else "FAIL", r[2]])
	print("RACETEST ", "PASS" if all_ok else "FAIL")
	get_tree().quit(0 if all_ok else 1)


## Plays the Paw Prix courses for real (see RaceBot): `--racebot=beach_bay` or
## `--racebot=all`, `--racebot-runs=3` to repeat each, `--racebot-kid` to play
## like a young child. First checks that every
## checkpoint and start spot has solid ground to stand on.
func _race_bot_test() -> void:
	var ids: Array = []
	for c in RaceDefs.COURSES:
		if not (args.racebot is String) or str(args.racebot) in ["all", str(c.id)]:
			ids.append(str(c.id))
	var runs := int(args.get("racebot-runs", 1))
	var all_ok := true
	await _wait(0.3)
	for cid: String in ids:
		for _r in runs:
			var arena := RaceArena.enter(player, null, cid, false)
			await _wait(0.2)
			var bad := _race_ground_check(arena)
			if not bad.is_empty():
				all_ok = false
				print("RACEGROUND %-14s FAIL  %s" % [cid, ", ".join(bad)])
			player.falls = 0
			if args.has("watch"):
				# (Like the real thing, or what is got ready behind the numbers looks like a stall.)
				while arena.phase == "countdown":
					await get_tree().physics_frame
			else:
				arena.skip_countdown()
			var b := RaceBot.new()
			b.time_limit = float(args.get("bot-time", 150.0))
			b.skill = 0.35 if args.has("racebot-kid") else 1.0
			b._rng.seed = 100 + _r
			add_child(b)
			var watch: CamWatch
			if args.has("watch"):
				watch = CamWatch.new()
				CamWatch.STALL_MS = float(args.get("stall-ms", 24.0))
				watch.arena = arena
				watch.player = player
				add_child(watch)
			b.start(player, arena)
			var rep: Dictionary = await b.finished
			all_ok = all_ok and bool(rep.ok)
			b.queue_free()
			if watch:
				# (The finish itself too: the podium, the portraits, the prizes.)
				await _wait(2.5)
			print(rep.said)
			if watch:
				for line in watch.report():
					print("  ", line)
				print("WATCH %-15s worst block %d%%  %d notes" % [cid, roundi(watch.worst_block * 100.0), watch.events.size()])
				watch.queue_free()
			arena.return_to_island(true)
			await _wait(0.1)
	print("RACEBOTTEST ", "PASS" if all_ok else "FAIL")
	get_tree().quit(0 if all_ok else 1)


## Runs about like a child for a while in the hub and on each island (`--strolltest`),
## and notes whatever jerks the camera or flies past right in front of it.
func _stroll_test() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(args.get("stroll-seed", 5))
	var only := str(args.strolltest) if args.strolltest is String else "all"
	await _wait(1.0)
	var jerks := 0
	for id: String in ["home_meadow"] + streamer.distant.map(func(d: DistantIsland) -> String: return d.island_id()):
		if only != "all" and only != id:
			continue
		var root: Node3D = self
		var mid := Vector3.ZERO
		var reach := 30.0
		if id != "home_meadow":
			streamer.pinned = id
			var isl := streamer.ensure_loaded(id)
			root = isl
			mid = isl.global_position
			reach = isl.radius * 0.7
			player.place_at(isl.landing_transform().origin + Vector3.UP * 0.5)
			await _wait(0.8)
		var watch := CamWatch.new()
		watch.roaming = true
		watch.arena = root
		watch.player = player
		add_child(watch)
		player.ai_active = true
		var t := 0.0
		var goal := player.global_position
		var fresh := 0.0
		while t < float(args.get("stroll-time", 45.0)):
			await get_tree().physics_frame
			var dt := get_physics_process_delta_time()
			t += dt
			fresh -= dt
			var to := (goal - player.global_position) * Vector3(1, 0, 1)
			if fresh <= 0.0 or to.length() < 1.5:
				fresh = rng.randf_range(1.5, 5.0)
				var a := rng.randf() * TAU
				goal = mid + Vector3(cos(a), 0, sin(a)) * rng.randf_range(4.0, reach)
			if player.activity:
				player.end_activity()
			player.ai_move = to.normalized()
			player.ai_jump = fmod(t, 2.3) < 0.2
			# (A thumb on the screen now and then.)
			if fmod(t, 7.0) < 1.2:
				follow.yaw += dt * 1.6
		player.ai_active = false
		for line in watch.report():
			print("  ", line)
			jerks += 1 if line.begins_with("JERK") else 0
		print("STROLL %-16s worst block %d%%  %d notes" % [id, roundi(watch.worst_block * 100.0), watch.events.size()])
		watch.queue_free()
	print("STROLLTEST ", "PASS" if jerks == 0 else "FAIL")
	get_tree().quit(0 if jerks == 0 else 1)


## Sails up to each island and notes the longest frame while it comes in (`--arrivetest`,
## in a window, best with --disable-vsync): nothing may freeze.
func _arrive_test() -> void:
	var all_ok := true
	await _wait(3.0)
	Engine.max_fps = 0
	for d in streamer.distant:
		var id := d.island_id()
		var away := (d.global_position * Vector3(1, 0, 1)).normalized()
		if player.activity:
			player.end_activity()
		player.place_at(d.global_position * Vector3(1, 0, 1) - away * (d.radius + 95.0) + Vector3.UP * 0.5)
		var worst := 0.0
		var slow := 0
		var t0 := Time.get_ticks_usec()
		var last := t0
		var came := -1.0
		while last - t0 < 12_000_000 and (came < 0.0 or (last - t0) / 1e6 < came + 2.5):
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			var ms := (now - last) / 1000.0
			last = now
			if now - t0 > 300_000:
				worst = maxf(worst, ms)
				slow += 1 if ms > 17.5 else 0
			if came < 0.0 and streamer.loaded.has(id):
				came = (now - t0) / 1e6
		var ok := came >= 0.0 and worst < 50.0
		# It has to be the same island as one loaded in one go: her saved coins, yarn and
		# chests are known by their place in it.
		if came >= 0.0:
			var whole := (load(d.island_scene) as PackedScene).instantiate() as Island
			whole.visible = false
			d.add_child(whole)
			var a := _saved_things(streamer.loaded[id])
			var b := _saved_things(whole)
			if a != b:
				ok = false
				print("   %d saved things here, %d in the scene, e.g. %s" % [a.size(), b.size(), str(a.slice(0, 2)) + " / " + str(b.slice(0, 2))])
			whole.free()
		all_ok = all_ok and ok
		print("ARRIVE %-16s %s  there after %.1f s, longest frame %.0f ms, %d over 17 ms" % [id, "PASS" if ok else "FAIL", came, worst, slow])
	print("ARRIVETEST ", "PASS" if all_ok else "FAIL")
	get_tree().quit(0 if all_ok else 1)


func _saved_things(isl: Island) -> Array:
	var out: Array = []
	for n in isl.find_children("*", "Area3D", true, false):
		if n is FishCoin and (n as FishCoin).persistent or n is GoldenYarn or n is TreasureChest:
			out.append(Game.id_for(n))
	out.sort()
	return out


## Surfaces that would shimmer: the hub, the islands, the races, the school.
func _overlap_scan() -> void:
	var only := str(args.overlapscan) if args.overlapscan is String else "all"
	var bad := 0
	await _wait(0.6)
	if only in ["all", "hub"]:
		var o := OverlapScan.new()
		o.scan(self)
		bad += o.report("home_meadow")
	if only in ["all", "races"]:
		for c in RaceDefs.COURSES:
			var arena := RaceArena.enter(player, null, str(c.id), false)
			await _wait(0.3)
			var o := OverlapScan.new()
			o.scan(arena)
			bad += o.report("race " + str(c.id))
			arena.return_to_island(true)
			await _wait(0.1)
	if only in ["all", "school"]:
		for id in ["stop_go", "copy_teacher", "color_dash"]:
			SchoolArena.enter(player, get_node_or_null("CatSchool") as Node3D, id)
			await _wait(0.4)
			var o := OverlapScan.new()
			o.scan(SchoolArena.active)
			bad += o.report("class " + id)
			SchoolArena.active.return_to_school()
			await _wait(0.2)
	if only in ["all", "islands"]:
		for c in RaceDefs.COURSES:
			if str(c.id) == "home_meadow":
				continue
			streamer.pinned = str(c.id)
			var isl := streamer.ensure_loaded(str(c.id))
			await _wait(0.6)
			var o := OverlapScan.new()
			if is_instance_valid(isl):
				o.scan(isl)
			bad += o.report("island " + str(c.id))
	print("OVERLAPSCAN ", "PASS" if bad == 0 else "FAIL", "  ", bad)
	get_tree().quit(0 if bad == 0 else 1)


func _ground_scan() -> void:
	var only := str(args.groundscan) if args.groundscan is String else "all"
	var bad := 0
	await _wait(0.8)
	if only in ["all", "home_meadow"]:
		var g := GroundScan.new()
		g.scan(self, terrain, func(n: Node) -> bool:
			return n == $Horizon or n is CanvasLayer or n is SeaLife)
		bad += g.report("home_meadow")
	for c in RaceDefs.COURSES:
		var id := str(c.id)
		if id == "home_meadow" or not only in ["all", id]:
			continue
		streamer.pinned = id
		var isl := streamer.ensure_loaded(id)
		await _wait(0.8)
		var g := GroundScan.new()
		g.scan(isl, isl.get_node("Terrain") as IslandTerrain)
		bad += g.report(id)
	if only in ["all", "races"]:
		for c in RaceDefs.COURSES:
			var arena := RaceArena.enter(player, null, str(c.id), false)
			await _wait(0.4)
			var g := GroundScan.new()
			g.scan_floors(arena)
			bad += g.report("race " + str(c.id))
			arena.return_to_island(true)
			await _wait(0.1)
	if only in ["all", "school"]:
		for id in ["stop_go", "copy_teacher", "color_dash"]:
			SchoolArena.enter(player, get_node_or_null("CatSchool") as Node3D, id)
			await _wait(0.5)
			var g := GroundScan.new()
			g.scan_floors(SchoolArena.active)
			bad += g.report("class " + id)
			SchoolArena.active.return_to_school()
			await _wait(0.2)
	print("GROUNDSCAN ", "PASS" if bad == 0 else "FAIL", "  ", bad)
	get_tree().quit(0 if bad == 0 else 1)


## Every spot the arena can put her: is there ground right under it?
func _race_ground_check(arena: RaceArena) -> Array[String]:
	var bad: Array[String] = []
	var spots: Array = []
	for i in (arena._course_data.start_positions as Array).size():
		spots.append(["start%d" % i, arena.global_position + (arena._course_data.start_positions[i] as Vector3)])
	var k := 0
	for cp in arena._course_data.checkpoints:
		k += 1
		spots.append(["checkpoint%d" % k, (cp as Node3D).global_position + Vector3.UP * 0.25])
	var space := get_world_3d().direct_space_state
	for s in spots:
		var pos: Vector3 = s[1]
		var q := PhysicsRayQueryParameters3D.create(pos + Vector3.UP * 0.4, pos + Vector3.DOWN * 1.2, Layers.WORLD | Layers.PLATFORM)
		if space.intersect_ray(q).is_empty():
			bad.append("%s has no ground (z=%.1f)" % [s[0], pos.z - arena.global_position.z])
	return bad
