## 游戏状态管理器
## 职责：管理核心游戏状态，协调各系统
class_name GameManager
extends Node

# ─────────────────────────────────────────────
# 核心游戏状态
# ─────────────────────────────────────────────
var player_stats: CharacterStats
var current_monster: MonsterData
var player_current_hp: float = 0.0
var current_gold: int = 0
var total_kills: int = 0
var game_over: bool = false

## 地图进度
var _in_boss_fight: bool = false
var _boss_force_counter: int = 0
var _endless_loop: int = 0

## 塔罗牌回城次数
var retreat_charges: int = 0

# ─────────────────────────────────────────────
# 系统引用（由main.gd注入）
# ─────────────────────────────────────────────
var data_manager: DataManager
var equipment_system: EquipmentSystem
var map_system: MapSystem
var tarot_system: TarotSystem
var tag_system: TagSystem
var talent_system: TalentSystem
var battle_simulator: BattleSimulator

# ─────────────────────────────────────────────
# 信号
# ─────────────────────────────────────────────
signal state_changed(state_name: String, value: Variant)
signal gold_changed(new_amount: int)
signal kills_changed(new_count: int)
signal hp_changed(current: float, maximum: float)
signal monster_changed(monster: MonsterData)
signal game_over_triggered(won: bool, stats: Dictionary)

# ─────────────────────────────────────────────
# 初始化
# ─────────────────────────────────────────────
func init_systems(
	dm: DataManager,
	es: EquipmentSystem,
	ms: MapSystem,
	ts: TarotSystem,
	tgs: TagSystem,
	tls: TalentSystem,
	bs: BattleSimulator
) -> void:
	data_manager = dm
	equipment_system = es
	map_system = ms
	tarot_system = ts
	tag_system = tgs
	talent_system = tls
	battle_simulator = bs

func start_new_game() -> void:
	_init_player()
	_init_equipment()
	_init_map()
	_start_next_monster()
	_refresh_retreat_charges()
	
	game_over = false
	current_gold = 0
	total_kills = 0
	_endless_loop = 0
	_boss_force_counter = 0
	
	setup_battle()

func _init_player() -> void:
	player_stats = CharacterStats.new()
	player_stats.display_name = data_manager.get_player_name()
	player_stats.level = 1
	player_stats.max_level = data_manager.get_max_level()
	player_stats.max_crit_rate = data_manager.get_crit_rate_cap()
	player_stats.overflow_crit_to_crit_dmg = data_manager.get_overflow_crit_to_cd_ratio()
	player_stats.set_level_table(data_manager._player_level_table)
	player_stats.refresh_from_table()
	player_current_hp = get_max_hp()

func _init_equipment() -> void:
	equipment_system.init(data_manager)

func _init_map() -> void:
	map_system.init(data_manager)

# ─────────────────────────────────────────────
# 状态查询
# ─────────────────────────────────────────────
func get_max_hp() -> float:
	var hp: float = player_stats.get_total_hp() + equipment_system.get_total_hp_bonus() + tarot_system.get_total_bonus_hp()
	## 天赋加成：魔法少女积累生命
	if talent_system != null:
		hp += talent_system.state.get_magic_girl_hp_bonus()
	return hp

func get_total_defense() -> float:
	var def: float = player_stats.get_total_defense() + equipment_system.get_total_defense_bonus()
	## 天赋加成
	if talent_system != null:
		def += talent_system.get_bonus_defense(player_stats.get_total_defense(), _get_armor_level())
	return def

func get_total_attack() -> float:
	var base: float = player_stats.get_total_attack() + equipment_system.get_total_attack_bonus()
	base += _get_tarot_attack_bonus()
	## 天赋加成
	if talent_system != null:
		base += talent_system.get_bonus_attack(player_stats.get_total_attack(), _get_weapon_level())
	return base

func _get_tarot_attack_bonus() -> float:
	var t: float = tarot_system.get_total_bonus_attack()
	t += tarot_system.get_chariot_attack(get_max_hp(), player_current_hp)
	t += tarot_system.get_moon_attack(get_total_defense())
	
	var accessory_lv: int = _get_accessory_level()
	t += tarot_system.get_devil_attack(accessory_lv)
	
	var total_cd: float = _get_total_crit_dmg_raw()
	t += tarot_system.get_strength_attack(total_cd)
	t += tarot_system.get_fool_attack(current_gold)
	return t

func _get_weapon_level() -> int:
	var weapon: EquipmentData = equipment_system.equipped_items.get(EquipmentData.EquipType.WEAPON)
	return 0 if weapon == null else weapon.enhance_level

func _get_armor_level() -> int:
	var armor: EquipmentData = equipment_system.equipped_items.get(EquipmentData.EquipType.ARMOR)
	return 0 if armor == null else armor.enhance_level

func _get_accessory_level() -> int:
	var acc: EquipmentData = equipment_system.equipped_items.get(EquipmentData.EquipType.ACCESSORY)
	return 0 if acc == null else acc.enhance_level

func _get_total_crit_dmg_raw() -> float:
	var ecd: float = equipment_system.get_total_crit_damage_bonus()
	var raw_cr: float = player_stats.get_crit_rate() + equipment_system.get_total_crit_rate_bonus() + tarot_system.get_total_bonus_crit_rate_pct() / 100.0
	var overflow_cr: float = maxf(raw_cr - player_stats.max_crit_rate, 0.0)
	var overflow_cd: float = overflow_cr * player_stats.overflow_crit_to_crit_dmg
	return player_stats.get_crit_damage() + ecd + tarot_system.get_total_bonus_crit_dmg_pct() / 100.0 + overflow_cd

func _refresh_retreat_charges() -> void:
	## 塔罗牌回城次数（女祭司 + 皇帝）
	var tarot_charges: int = tarot_system.get_high_priestess_charges() + tarot_system.get_emperor_charges()
	## 天赋回城次数（穿越者）
	var talent_charges: int = 0
	if talent_system != null:
		talent_charges = talent_system.get_back_charges()
	## 总计
	retreat_charges = tarot_charges + talent_charges

# ─────────────────────────────────────────────
# 怪物管理
# ─────────────────────────────────────────────
func _start_next_monster() -> void:
	## Boss强制机制
	if map_system.boss_available and not _in_boss_fight:
		if _boss_force_counter > 0 and randi() % 100 < _boss_force_counter * 10:
			_start_boss_fight()
			return
	
	var info: Dictionary = map_system.get_next_monster_info()
	var lv: int = info.get("level", 1)
	
	current_monster = MonsterData.create(lv, data_manager)
	current_monster.reset_hp()
	current_monster.tags = tag_system.generate_tags_for_monster(current_monster.level, current_monster.is_boss, data_manager)
	_in_boss_fight = false
	
	monster_changed.emit(current_monster)

func _start_boss_fight() -> void:
	var boss_lv: int = map_system.get_boss_level()
	current_monster = MonsterData.create(boss_lv, data_manager)
	current_monster.reset_hp()
	current_monster.tags = tag_system.generate_tags_for_monster(current_monster.level, current_monster.is_boss, data_manager)
	_in_boss_fight = true
	
	monster_changed.emit(current_monster)

func can_challenge_boss() -> bool:
	return map_system.can_challenge_boss() and not _in_boss_fight

# ─────────────────────────────────────────────
# 战斗相关
# ─────────────────────────────────────────────
func setup_battle() -> void:
	_sync_tarot_to_stats()
	battle_simulator.setup_battle(
		player_stats, current_monster,
		equipment_system.get_all_equipped(),
		get_total_defense(),
		data_manager.get_damage_formula_config(),
		player_stats.max_crit_rate,
		player_stats.overflow_crit_to_crit_dmg,
		data_manager
	)
	battle_simulator.sync_state(player_current_hp, current_monster.current_hp, get_total_defense(), player_stats.level)

func execute_battle_round(action: int) -> Dictionary:
	_sync_tarot_to_stats()
	battle_simulator.sync_state(player_current_hp, current_monster.current_hp, get_total_defense(), player_stats.level)
	
	## 天赋：举棋不定 - 50%概率随机变成另一种决策
	if talent_system != null and talent_system.should_randomize_action():
		var original_action: int = action
		action = talent_system.get_randomized_action(action)
		if action != original_action:
			var action_names: Dictionary = {0: "攻击", 1: "防御", 2: "洞察"}
			print("[Talent] 举棋不定：%s → %s" % [action_names.get(original_action, "?"), action_names.get(action, "?")])
	
	var result: Dictionary = battle_simulator.execute_round(action, tag_system, tarot_system)
	
	## 天赋效果处理
	var yuyu_msg: String = ""
	if talent_system != null:
		## 玉玉症：每次决策损失生命
		var yuyu_result: Dictionary = talent_system.on_action_yuyu(player_current_hp, get_max_hp())
		if yuyu_result.get("hp_loss", 0) > 0:
			player_current_hp -= yuyu_result.get("hp_loss", 0)
			yuyu_msg = yuyu_result.get("msg", "")
			## 玉玉症转化的金币
			var yuyu_gold: float = yuyu_result.get("gold_gain", 0)
			if yuyu_gold > 0:
				current_gold += int(yuyu_gold)
				gold_changed.emit(current_gold)
		
		## 举棋不定：额外伤害
		if talent_system.has_talent(TalentSystem.TalentId.INDECISIVE):
			var extra_dmg_pct: float = talent_system.get_extra_damage_pct()
			var extra_dmg: float = get_total_attack() * extra_dmg_pct
			current_monster.current_hp = maxf(current_monster.current_hp - extra_dmg, 0)
			print("[Talent] 举棋不定额外伤害: %.0f" % extra_dmg)
		
		## 魔法少女：洞察时永久提升属性
		if action == 2:  ## INSPECT
			var mg_result: Dictionary = talent_system.on_inspect_magical_girl()
			if mg_result.get("atk_gain", 0) > 0:
				hp_changed.emit(player_current_hp, get_max_hp())  ## 刷新显示
		
		## 剑心通明：暴击时永久+2攻
		if result.get("player_crit", false):
			var sh_result: Dictionary = talent_system.on_crit_sword_heart()
			if sh_result.get("atk_gain", 0) > 0:
				print("[Talent] 剑心通明暴击成长")
	
	player_current_hp = result.get("player_hp", player_current_hp)
	current_monster.current_hp = result.get("monster_hp", current_monster.current_hp)
	
	hp_changed.emit(player_current_hp, get_max_hp())
	
	## 添加玉玉症消息到结果中
	if not yuyu_msg.is_empty():
		result["yuyu_msg"] = yuyu_msg
	
	return result

func _sync_tarot_to_stats() -> void:
	player_stats.tarot_bonus_attack = _get_tarot_attack_bonus()
	player_stats.tarot_bonus_crit_rate = tarot_system.get_total_bonus_crit_rate_pct() / 100.0
	player_stats.tarot_bonus_crit_dmg = tarot_system.get_total_bonus_crit_dmg_pct() / 100.0
	
	var tarot_ls: float = tarot_system.get_total_bonus_life_steal_pct() / 100.0
	var accessory_lv: int = _get_accessory_level()
	tarot_ls += tarot_system.get_devil_life_steal_pct(accessory_lv) / 100.0
	player_stats.tarot_bonus_life_steal = tarot_ls
	player_stats.tarot_devil_no_crit = tarot_system.has_devil()

# ─────────────────────────────────────────────
# 胜利/失败处理
# ─────────────────────────────────────────────
func handle_victory() -> Dictionary:
	total_kills += 1
	kills_changed.emit(total_kills)
	
	var raw_gold: int = randi_range(current_monster.gold_min, current_monster.gold_max)
	var gold_gain: int = int(float(raw_gold) * tarot_system.get_gold_multiplier())
	var qiangyu_mult: float = tag_system.calc_qiangyu_gold_mult(current_monster.tags)
	gold_gain = int(float(gold_gain) * qiangyu_mult)
	
	current_gold += gold_gain
	gold_changed.emit(current_gold)
	
	## 塔罗击杀回调
	var weapon_lv: int = 0
	var armor_lv: int = 0
	var w: EquipmentData = equipment_system.equipped_items.get(EquipmentData.EquipType.WEAPON)
	var a: EquipmentData = equipment_system.equipped_items.get(EquipmentData.EquipType.ARMOR)
	if w != null: weapon_lv = w.enhance_level
	if a != null: armor_lv = a.enhance_level
	tarot_system.on_kill(weapon_lv, armor_lv)
	
	var result: Dictionary = {
		"is_boss": _in_boss_fight,
		"gold_gain": gold_gain,
		"monster_name": current_monster.display_name,
		"map_changed": false,
		"new_map_name": "",
		"endless_unlocked": false,
		"endless_loop": 0,
	}
	
	if _in_boss_fight:
		var old_map = map_system.get_current_map()
		map_system.on_boss_kill()
		var new_map = map_system.get_current_map()
		
		if new_map != null and new_map.id != old_map.id:
			result.map_changed = true
			result.new_map_name = new_map.name
		elif new_map == null or new_map.id == old_map.id:
			## 打完第10张地图的Boss（100级祂），游戏胜利
			result.game_cleared = true
		
		_boss_force_counter = 0
		_in_boss_fight = false
	else:
		var unlocked_boss: bool = map_system.on_normal_kill()
		if unlocked_boss:
			_boss_force_counter = 0
		elif map_system.boss_available:
			_boss_force_counter += 1
	
	_start_next_monster()
	setup_battle()
	
	return result

func handle_defeat() -> bool:
	## 太阳复活
	if tarot_system.sun_revive_available:
		tarot_system.sun_revive_available = false
		player_current_hp = get_max_hp()
		hp_changed.emit(player_current_hp, get_max_hp())
		return true
	
	## 皇帝复活
	if tarot_system.check_emperor_revive():
		player_current_hp = get_max_hp()
		hp_changed.emit(player_current_hp, get_max_hp())
		return true
	
	## 真正死亡
	game_over = true
	var score: int = _calculate_score()
	
	game_over_triggered.emit(false, {
		"level": player_stats.level,
		"kills": total_kills,
		"gold": current_gold,
		"score": score,
		"map": map_system.get_map_display_text(),
	})
	
	_save_score_history(score)
	return false

func _calculate_score() -> int:
	var s: int = player_stats.level * player_stats.level
	s += total_kills * 100
	s += int(current_gold / 10)
	s += _endless_loop * 10000
	return s

func _save_score_history(score: int) -> void:
	var save_path: String = "user://score_history.json"
	var history: Array = []
	if FileAccess.file_exists(save_path):
		var file: FileAccess = FileAccess.open(save_path, FileAccess.READ)
		if file != null:
			var json_str: String = file.get_as_text()
			var json: JSON = JSON.new()
			if json.parse(json_str) == OK and json.data is Array:
				history = json.data as Array
			file.close()
	
	history.append({
		"score": score,
		"level": player_stats.level,
		"kills": total_kills,
		"gold": current_gold,
		"endless_loop": _endless_loop,
		"map": map_system.get_map_display_text(),
		"timestamp": Time.get_datetime_string_from_system(),
	})
	
	if history.size() > 50:
		history = history.slice(history.size() - 50, history.size())
	
	var file2: FileAccess = FileAccess.open(save_path, FileAccess.WRITE)
	if file2 != null:
		file2.store_string(JSON.stringify(history, "\t"))
		file2.close()

# ─────────────────────────────────────────────
# 装备操作
# ─────────────────────────────────────────────
func enhance_equipment(slot: EquipmentData.EquipType) -> Dictionary:
	var equip: EquipmentData = equipment_system.equipped_items.get(slot)
	if equip == null:
		return {"success": false, "error": "no_equipment"}
	
	var cost: int = equipment_system.get_enhance_cost(slot)
	if current_gold < cost:
		return {"success": false, "error": "not_enough_gold", "cost": cost}
	
	current_gold -= cost
	gold_changed.emit(current_gold)
	
	var old_name: String = equip.get_current_name()
	var old_lv: int = equip.enhance_level
	var success: bool = equipment_system.enhance_equipment(slot)
	
	if not success:
		tarot_system.on_enhance_fail()
	
	return {
		"success": success,
		"old_name": old_name,
		"new_name": equip.get_current_name(),
		"old_level": old_lv,
		"new_level": equip.enhance_level,
	}

# ─────────────────────────────────────────────
# 升级操作
# ─────────────────────────────────────────────
func upgrade_level() -> Dictionary:
	if player_stats.level >= player_stats.max_level:
		return {"success": false, "error": "max_level"}
	
	var cost: int = data_manager.get_level_up_cost(player_stats.level)
	if current_gold < cost:
		return {"success": false, "error": "not_enough_gold", "cost": cost}
	
	current_gold -= cost
	gold_changed.emit(current_gold)
	
	player_stats.level_up()
	player_current_hp = get_max_hp()
	
	hp_changed.emit(player_current_hp, get_max_hp())
	
	var tarot_cards: Array = tarot_system.check_level_trigger(player_stats.level)
	
	return {
		"success": true,
		"new_level": player_stats.level,
		"tarot_triggered": not tarot_cards.is_empty(),
		"tarot_cards": tarot_cards,
	}

# ─────────────────────────────────────────────
# 塔罗牌操作
# ─────────────────────────────────────────────
func pick_tarot_card(index: int, pending_cards: Array) -> Array:
	if index >= pending_cards.size():
		return []
	
	var chosen = pending_cards[index]
	var result = tarot_system.pick_card(chosen, equipment_system)
	
	## 获得塔罗牌后刷新回城次数（女祭司/皇帝）
	_refresh_retreat_charges()
	
	return result

# ─────────────────────────────────────────────
# 地图操作
# ─────────────────────────────────────────────
func go_back_map() -> bool:
	if retreat_charges <= 0:
		return false
	if not map_system.can_go_back():
		return false
	
	retreat_charges -= 1
	map_system.go_back_map()
	_start_next_monster()
	setup_battle()
	
	return true

func challenge_boss() -> bool:
	if not can_challenge_boss():
		return false
	
	_start_boss_fight()
	setup_battle()
	return true
