extends SceneTree

const FESTIVAL = preload("res://scripts/festival_state.gd")
const MAIN_STORY = preload("res://scripts/main_story_state.gd")

class StoryStub:
	extends RefCounted
	var done: Dictionary = {}

	func did(id: String) -> bool:
		return done.has(id)

	func mark(ids: Array[String]) -> void:
		for id: String in ids:
			done[id] = true


var failures: int = 0
var story := StoryStub.new()
var festival
var wallet: Node


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	wallet = root.get_node("WalletManager")
	wallet.restore_balance(0, false)
	festival = FESTIVAL.new()
	_check(festival.configure(story, wallet), "Festival catalog configures.")
	_check(festival.status("fest_01") == FESTIVAL.LOCKED, "fest_01 starts locked.")
	story.mark(["meet_lan", "meet_sau"])
	_check(festival.status("fest_01") == FESTIVAL.AVAILABLE and festival.board_open(), "Two neighbors open fest_01 and the board.")
	_complete("fest_01", ["", "", ""])
	_check(festival.status("fest_01") == FESTIVAL.READY, "fest_01 becomes ready.")
	var before: int = wallet.get_balance()
	_check(festival.claim("fest_01").is_empty(), "fest_01 reward can be claimed.")
	_check(wallet.get_balance() == before + 15000, "Required reward is paid once.")
	_check(not festival.claim("fest_01").is_empty() and wallet.get_balance() == before + 15000, "Required reward cannot repeat.")

	story.mark(["park_tuan"])
	_complete("fest_02", ["bamboo"])
	_check(festival.claim("fest_02").is_empty() and festival.sparkle() == 1, "fest_02 adds one sparkle after claim.")
	_check(festival.status("fest_03") == FESTIVAL.AVAILABLE, "fest_02 opens fest_03.")
	_check(festival.start("fest_03"), "fest_03 starts.")
	wallet.restore_balance(0, false)
	_check(not festival.advance("fest_03", "children_lanterns", "buy").is_empty(), "Buying materials fails safely without money.")
	_check(festival.advance("fest_03", "children_lanterns", "teach").is_empty(), "Teaching is the free fallback.")
	_check(festival.claim("fest_03").is_empty() and festival.sparkle() == 2, "fest_03 reward and sparkle are single-use.")

	story.mark(["yard_invite"])
	_check(_complete_branch("share"), "fest_04 share branch completes.")
	var share_save: Dictionary = festival.capture()
	_check(festival.can_restore(share_save), "Current festival save validates.")
	var restored = FESTIVAL.new()
	_check(restored.configure(story, wallet), "Restored festival configures.")
	restored.restore(share_save)
	_check(restored.did("fest_04") and restored.response("stall_peace") == "share", "Continue restores the share choice.")

	var merge_story := StoryStub.new()
	merge_story.mark(["meet_lan", "meet_sau", "yard_invite"])
	var merge = FESTIVAL.new()
	_check(merge.configure(merge_story, wallet), "Merge branch state configures.")
	_check(merge.start("fest_04"), "fest_04 merge branch starts.")
	_check(merge.advance("fest_04", "stall_peace", "merge").is_empty(), "fest_04 merge choice succeeds.")
	_check(merge.claim("fest_04").is_empty() and merge.response("stall_peace") == "merge", "fest_04 merge choice persists.")

	story.mark(["help_greens", "help_dry"])
	_complete("fest_05", ["", "", "combine"])
	_check(festival.claim("fest_05").is_empty(), "fest_05 completes after two market jobs.")
	story.mark(["choose_recipe"])
	_complete("fest_06", ["cup", "bag", "memory"])
	_check(festival.claim("fest_06").is_empty() and festival.sparkle() == 3, "fest_06 completes and adds sparkle.")

	# Phase 8 · Chương 3 Đêm Rằm: fest_07–10, hai đường tới Bà Hai, fest_08/fest_09 hai cách lưu đúng.
	_check(festival.start("fest_07"), "fest_07 opens after Chương 1–2.")
	var fest07_step1: Dictionary = festival.pending_step("fest_07")
	_check(fest07_step1["target"] == "chu_bay", "fest_07 first step targets Chú Bậy at Bến xe.")
	_check(festival.advance("fest_07", "meet_chu_bay", "").is_empty(), "fest_07 meet Chú Bảy.")
	var fest07_step2: Dictionary = festival.pending_step("fest_07")
	_check(fest07_step2["target"] == "drum_lion", "fest_07 second step targets trống/lân at trường học.")
	_check(festival.advance("fest_07", "find_drum", "").is_empty(), "fest_07 find drum/lion.")
	_check(festival.claim("fest_07").is_empty(), "fest_07 reward paid once.")

	var fest08_opts: Array = festival.pending_step("fest_08").get("options")
	_check(fest08_opts.any(func(o: Dictionary) -> bool: return o["id"] == "standard") and fest08_opts.any(func(o: Dictionary) -> bool: return o["id"] == "quick"), "fest_08 có hai cách: chuẩn và nhanh.")
	_complete("fest_08", ["standard"])
	_check(festival.claim("fest_08").is_empty() and festival.response("fix_electric") == "standard", "fest_08 chuẩn lưu đúng.")
	var fest08b = FESTIVAL.new()
	_check(fest08b.configure(story, wallet), "fest_08 restore configures.")
	fest08b.restore(festival.capture())
	_check(fest08b.response("fix_electric") == "standard", "Continue restores fest_08 choice.")

	var fest09_opts: Array = festival.pending_step("fest_09").get("options")
	_check(fest09_opts.any(func(o: Dictionary) -> bool: return o["id"] == "via_chu_bay") and fest09_opts.any(func(o: Dictionary) -> bool: return o["id"] == "direct"), "fest_09 hai đường cùng tới Bà Hai.")
	_complete("fest_09", ["via_chu_bay"])
	_check(festival.claim("fest_09").is_empty() and festival.response("reconcile") == "via_chu_bay", "fest_09 via Chú Bảy lưu đúng.")

	var fest10_opts: Array = festival.pending_step("fest_10").get("options")
	_check(fest10_opts.size() == 2, "fest_10 có hai nhịp luyện trống.")
	_complete("fest_10", ["slow"])
	_check(festival.claim("fest_10").is_empty() and festival.sparkle() == 4, "fest_10 completes và cộng sparkle.")

	var legacy: Dictionary = {"version": 1, "responses": {"fest_01": ""}, "sparkle": 0}
	_check(festival.can_restore(legacy), "F1 save validates.")
	var migrated = FESTIVAL.new()
	_check(migrated.configure(story, wallet), "Migration target configures.")
	migrated.restore(legacy)
	_check(migrated.did("fest_01"), "F1 completion migrates without replaying reward.")
	var story_migration = MAIN_STORY.new()
	_check(story_migration._restored_responses({"version": 4, "responses": {"theme": "kitchen"}})["theme"] == "self_serve", "Old kitchen theme migrates to the serving assignment.")
	_check(story_migration._restored_responses({"version": 4, "responses": {"theme": "games"}})["theme"] == "serve", "Old games theme migrates to Tuấn serving portions.")

	story.mark(["start_festival", "join_festival", "closing"])
	for old: Dictionary in [{}, legacy, {"version": 2, "records": {}}]:
		migrated.restore(old)
		_check(migrated.program == FESTIVAL.Program.FIREWORKS, "Legacy celebrations keep fireworks.")
		_check(migrated.party_done and not migrated.start("fest_14") and not migrated.claim("fest_14").is_empty(), "Old ending stays complete without extra cash")
		_check(migrated.can_restore(migrated.capture()), "Migrated save validates")
	var future: Dictionary = migrated.capture()
	future.version += 1
	_check(not migrated.can_restore(future), "Unknown future festival format is rejected.")
	migrated.restore({"version": 3, "records": {}, "party_done": false, "wish": ""})
	_check(migrated.program == FESTIVAL.Program.UNSET, "Pre-party v3 saves use live reputation.")
	await preload("res://tests/audio_cleanup.gd").drain(self)
	print("Festival story smoke complete. Failures: %d" % failures)
	quit(1 if failures > 0 else 0)


func _complete(id: String, options: Array[String]) -> void:
	_check(festival.start(id), id + " starts.")
	for option: String in options:
		var step: Dictionary = festival.pending_step(id)
		_check(festival.advance(id, step["id"], option).is_empty(), id + " advances: " + step["id"])


func _complete_branch(option: String) -> bool:
	if not festival.start("fest_04"):
		return false
	if not festival.advance("fest_04", "stall_peace", option).is_empty():
		return false
	return festival.claim("fest_04").is_empty() and festival.response("stall_peace") == option


func _check(condition: bool, message: String) -> void:
	if condition:
		return
	failures += 1
	push_error("Festival story: " + message)
