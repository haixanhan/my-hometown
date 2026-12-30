extends Node2D

const Rules = preload("res://scripts/luck_rules.gd")
const Art = preload("res://scripts/luck_art.gd")
const Walk = preload("res://scripts/luck_walk.gd")
const DB = preload("res://scripts/item_database.gd")
var life: Node
var hero: CharacterBody2D
var street: Node
var walk := Walk.new()
var leaving_home := false
var event := ""
var feedback := ""
var age := 0.0
var pending := false
var origin := Vector2.ZERO
var book: Dictionary:
	get:
		var day: int = life._clock.get_day()
		if life.state.luck.get("day",0) != day:
			life.state.luck = Rules.start(day,life.state.luck)
		return life.state.luck


func setup(host: Node) -> void:
	life = host
	hero = life._player
	street = life.humor.street
	z_index = 9
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	walk.setup(self)
	if not hero.dialogue_manager.dialogue_closed.is_connected(_after_chat):
		hero.dialogue_manager.dialogue_closed.connect(_after_chat)


func _after_chat() -> void:
	if hero.dialogue_manager.current_speaker in ["Bà Sáu","Bác Tư"] and not life._area.is_player_indoors():
		_try_gift.call_deferred()


func _try_gift() -> void:
	if is_inside_tree() and life.incidents.quiet() and life.humor.active=="":
		chance("L26",.3)


# A quote and its confirmation must always use the same roll.
func roll(key: String, index := 0) -> float:
	return float(hash([life.state.site_seed,int(book.day),key,index]) % 1000000)/1000000.0


func multiplier(id: String) -> float:
	var factor := 1.0 + clampf((book.wait-300.0)/300.0,0,1)
	if "L37" in book.used:
		factor *= 1.5
	if life.state.energy < 20 and Rules.ENERGY.has(id):
		factor *= 2
	if WalletManager.get_balance()-QuestManager.get_fish_sauce_reserve()<15000 and (Rules.MONEY.has(id) or id=="L01"):
		factor *= 1.75
	var trouble: Dictionary = life.state.incidents
	if trouble.get("cooldown",0)>60 and trouble.get("day",0)==book.day:
		for cost in trouble.entries.values():
			if cost>0:
				factor *= 1.5
				break
	return factor


func ready_for(id: String) -> bool:
	var incidents: Node = life.incidents
	return (Rules.eligible(book,id) and not life.state.incidents.has("bill")
		and incidents.pet==null and incidents.event=="" and not pending
		and (life.past==null or not is_instance_valid(life.past.film)))


func chance(id: String, probability: float) -> bool:
	if not ready_for(id):
		return false
	book.visits = mini(1000000,int(book.visits)+1)
	return roll(id,book.visits)<probability*multiplier(id) and give(id)


func give(id: String, saving := 0, at := Vector2.INF) -> bool:
	if not ready_for(id):
		return false
	var rare := id in Rules.RARE
	var cash := 0
	var gain: int = 5 if id=="D13" else Rules.ENERGY.get(id,0)
	var item := ""
	if id=="L01":
		var r := roll("note")
		cash = 2000 if r<.4 else (5000 if r<.75 else (10000 if r<.95 else (20000 if r<.99 else 50000)))
	elif Rules.MONEY.has(id):
		var values: Array = Rules.MONEY[id]
		cash = values[floori(roll(id+"cash")*values.size())]
	elif id=="L26":
		item = ["banh_bao","trai_cay","nuoc_mia","banh_trung_thu"][floori(roll("gift")*4)]
		if not InventoryManager.can_add_item(item):
			gain = DB.get_definition(item).energy
			item = ""
	elif id in ["L07","L22","L32","L36"] and saving<=0:
		return false
	var jackpot := cash>25000 and Rules.eligible(book,"L34")
	if not rare and not jackpot:
		if saving>25000-book.money:
			return false
		cash = mini(cash,25000-book.money-saving)
		gain = mini(gain,35-book.energy)
	gain = mini(gain,100-life.state.energy)
	cash = mini(cash,WalletManager.MAX_BALANCE-WalletManager.get_balance())
	if cash+gain+saving==0 and item=="" and id!="L37":
		return false
	if item!="" and not InventoryManager.add_item(item):
		return false
	Rules.record(book,id,cash+saving,gain,75+floori(46*roll(id+"delay")))
	var parts: Array[String] = []
	if cash>0:
		WalletManager.add_money(cash)
		parts.append("+"+WalletManager.format_vnd(cash))
	if gain>0:
		life.state.energy += gain
		life._panel.set_energy(life.state.energy)
		parts.append("+%d NL" % gain)
	if saving>0:
		parts.append("Bớt "+WalletManager.format_vnd(saving))
	if item!="":
		parts.append("+"+DB.get_definition(item).display_name)
	if id=="L37":
		parts.append("Ngày may mắn")
	feedback = " · ".join(parts)
	event = id
	origin = hero.global_position if at==Vector2.INF else at
	age = 0
	pending = true
	# Let the caller finish the purchase, rest or inventory mutation first.
	if id not in ["L07","L22","L36","L32","L04","L06","L17","L19"]:
		SaveManager.save_game.call_deferred()
	return true


func shop_offer(id: String, base: int) -> Array:
	if id not in ["banh_bao","tra_da","nuoc_mia"]:
		return ["",0]
	if ready_for("L36") and roll("L36")<.01:
		return ["L36",base]
	var left: int = 25000-book.money
	var discount := roundi(base*.3)
	if not book.bought and ready_for("L22") and roll("L22")<.35 and left>=discount:
		return ["L22",discount]
	if ready_for("L07") and roll("L07")<.3 and left>=1000:
		return ["L07",mini(left,mini(base-1000,1000*(1+floori(roll("round")*5))))]
	return ["",0]


func free_bowl() -> bool:
	return ready_for("L32") and roll("L32",life.state.pho.bowls)<.02


func _process(delta: float) -> void:
	var memory: bool = life.past!=null and (is_instance_valid(life.past.film) or life.past.world.timeout>0 or life.past.world.bubble.visible)
	if memory or not life.humor.idle() or life.action.mode!="" or life.rest.sitting or hero.playing_outside:
		walk.release_cat()
		if memory and life.humor.active.begins_with("L"):
			life.humor.dismiss()
		if event!="" or walk.decorated:
			queue_redraw()
		return
	book.cool = maxf(0,book.cool-delta)
	book.wait = minf(900,book.wait+delta)
	if event!="":
		if pending:
			if life.humor.active!="" or street._crowd.chatter.visible or life.humor.guests.code!="" or life.humor.road.mode!="":
				return
			pending = false
			var offset := Vector2(0,-55) if event in ["L23","L27"] else Vector2.ZERO
			life.humor.show_caption(event,hero,offset,Rules.LINES[event])
			street.play.fx.sound("bell",hero.global_position,1.2)
		age += delta
		walk.move_cat(age,delta)
		if age>=3:
			event = ""
			walk.release_cat()
		queue_redraw()
		return
	if life._area.is_player_indoors() or not life.incidents.quiet() or life.humor.active!="" or life.incidents.pet!=null or life.incidents.event!="":
		return
	walk.advance(delta)
	if walk.decorated:
		queue_redraw()


func _draw() -> void:
	if life==null or not life.humor.idle() or life.action.mode!="" or life.rest.sitting or hero.playing_outside:
		return
	if life.past!=null and (is_instance_valid(life.past.film) or life.past.world.timeout>0):
		return
	if not life._area.is_player_indoors():
		Art.street(self)
	if event!="" and not pending:
		Art.reward(self)
