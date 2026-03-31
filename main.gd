## 主场景控制器 - 纯粹数值游戏
## 职责: UI事件处理和战斗日志展示，所有游戏逻辑委托给Manager层

extends Control

# === UI节点引用 ===
@onready var gold_label: Label = $MainContainer/HeaderBar/GoldLabel
@onready var kill_label: Label = $MainContainer/HeaderBar/KillLabel
@onready var map_label: Label = $MainContainer/HeaderBar/MapLabel

@onready var player_info: Label = $MainContainer/TopSection/PlayerPanel/VBox/PlayerInfo
@onready var player_stats_rtl: RichTextLabel = $MainContainer/TopSection/PlayerPanel/VBox/PlayerStats
@onready var player_hp_bar: ProgressBar = $MainContainer/TopSection/PlayerPanel/VBox/HpBar
@onready var player_hp_text: Label = $MainContainer/TopSection/PlayerPanel/VBox/HpText

@onready var monster_info: Label = $MainContainer/TopSection/MonsterPanel/VBox/MonsterInfo
@onready var monster_stats_rtl: RichTextLabel = $MainContainer/TopSection/MonsterPanel/VBox/MonsterStats
@onready var monster_hp_bar: ProgressBar = $MainContainer/TopSection/MonsterPanel/VBox/HpBar
@onready var monster_hp_text: Label = $MainContainer/TopSection/MonsterPanel/VBox/HpText
@onready var attack_btn: Button = $MainContainer/ActionSection/AttackBtn
@onready var defend_btn: Button = $MainContainer/ActionSection/DefendBtn
@onready var inspect_btn: Button = $MainContainer/ActionSection/InspectBtn
@onready var monster_tags_rtl: RichTextLabel = $MainContainer/TopSection/MonsterPanel/VBox/TagsLabel
@onready var boss_btn: Button = $MainContainer/TopSection/MonsterPanel/VBox/BossBtn
@onready var back_map_btn: Button = $MainContainer/TopSection/MonsterPanel/VBox/BackMapBtn

@onready var map_progress_label: Label = $MainContainer/TopSection/MonsterPanel/VBox/MapProgress

@onready var battle_log: RichTextLabel = $MainContainer/TopSection/BattlePanel/VBox/BattleLog

@onready var weapon_info_rtl: RichTextLabel = $MainContainer/BottomSection/EquipmentPanel/VBox/EquipmentGrid/WeaponInfo
@onready var armor_info_rtl: RichTextLabel = $MainContainer/BottomSection/EquipmentPanel/VBox/EquipmentGrid/ArmorInfo
@onready var accessory_info_rtl: RichTextLabel = $MainContainer/BottomSection/EquipmentPanel/VBox/EquipmentGrid/AccessoryInfo
@onready var upgrade_info_rtl: RichTextLabel = $MainContainer/BottomSection/EquipmentPanel/VBox/UpgradeRow/UpgradeInfo

@onready var enhance_weapon_btn: Button = $MainContainer/BottomSection/EquipmentPanel/VBox/EquipmentGrid/EnhanceWeaponBtn
@onready var enhance_armor_btn: Button = $MainContainer/BottomSection/EquipmentPanel/VBox/EquipmentGrid/EnhanceArmorBtn
@onready var enhance_accessory_btn: Button = $MainContainer/BottomSection/EquipmentPanel/VBox/EquipmentGrid/EnhanceAccessoryBtn
@onready var enhance_weapon_10_btn: Button = $MainContainer/BottomSection/EquipmentPanel/VBox/EquipmentGrid/EnhanceWeapon10Btn
@onready var enhance_armor_10_btn: Button = $MainContainer/BottomSection/EquipmentPanel/VBox/EquipmentGrid/EnhanceArmor10Btn
@onready var enhance_accessory_10_btn: Button = $MainContainer/BottomSection/EquipmentPanel/VBox/EquipmentGrid/EnhanceAccessory10Btn
@onready var upgrade_level_btn: Button = $MainContainer/BottomSection/EquipmentPanel/VBox/UpgradeRow/UpgradeLevelBtn
@onready var upgrade_10_btn: Button = $MainContainer/BottomSection/EquipmentPanel/VBox/UpgradeRow/Upgrade10Btn

@onready var tarot_panel_rtl: RichTextLabel = $MainContainer/BottomSection/TarotPanel/VBox/TarotContent

@onready var game_over_panel: PanelContainer = $MainContainer/GameOverOverlay
@onready var game_over_label: Label = $MainContainer/GameOverOverlay/CenterBox/GameOverLabel

# === 系统引用 ===
@onready var battle_simulator: BattleSimulator = $Systems/BattleSimulator
@onready var equipment_system: EquipmentSystem = $Systems/EquipmentSystem
@onready var data_manager: DataManager = $Systems/DataManager
@onready var map_system: MapSystem = $Systems/MapSystem
@onready var tarot_system: TarotSystem = $Systems/TarotSystem
@onready var tag_system: TagSystem = $Systems/TagSystem
@onready var talent_system: TalentSystem = $Systems/TalentSystem

# === Manager层 ===
@onready var game_manager: GameManager = $Systems/GameManager
@onready var ui_manager: UIManager = $Systems/UIManager

# === 塔罗牌弹窗 ===
@onready var tarot_overlay: PanelContainer = $TarotOverlay
@onready var tarot_title: Label = $TarotOverlay/Center/VBox/Title
@onready var tarot_card1_btn: Button = $TarotOverlay/Center/VBox/CardsBox/Card1
@onready var tarot_card2_btn: Button = $TarotOverlay/Center/VBox/CardsBox/Card2
@onready var tarot_card3_btn: Button = $TarotOverlay/Center/VBox/CardsBox/Card3

# === 天赋选择弹窗 ===
@onready var talent_overlay: PanelContainer = $TalentOverlay
@onready var talent_title: Label = $TalentOverlay/Center/VBox/Title
@onready var talent1_btn: Button = $TalentOverlay/Center/VBox/TalentsBox/Talent1
@onready var talent2_btn: Button = $TalentOverlay/Center/VBox/TalentsBox/Talent2
@onready var talent3_btn: Button = $TalentOverlay/Center/VBox/TalentsBox/Talent3
@onready var reroll_btn: Button = $TalentOverlay/Center/VBox/RerollBtn

# === 运行时状态 ===
var _pending_talents: Array[Dictionary] = []
var _pending_tarot_cards: Array = []

func _ready() -> void:
	_sync_configs_from_excel()
	data_manager.load_all_configs()
	tarot_system.load_from_config(data_manager.get_tarot_config())
	equipment_system.init(data_manager)
	map_system.init(data_manager)

	game_manager.init_systems(data_manager, equipment_system, map_system, tarot_system, tag_system, talent_system, battle_simulator)
	ui_manager.init_nodes(self)
	ui_manager.init_systems(game_manager, equipment_system, map_system, tarot_system, tag_system, talent_system, data_manager)

	_connect_signals()
	game_manager.start_new_game()
	ui_manager.refresh_all()

	_log("[color=#FFD700]【纯粹数值】[/color]")
	_log("[color=#AAAAAA]攻击/防御/洞察 三选一[/color]")
	
	## 开局显示天赋选择
	_show_talent_selection()

func _connect_signals() -> void:
	## 注：GameManager信号已由UIManager连接处理，main.gd不再重复连接
	## 保留UI事件连接
	attack_btn.pressed.connect(_on_action_pressed.bind(BattleSimulator.Action.ATTACK))
	defend_btn.pressed.connect(_on_action_pressed.bind(BattleSimulator.Action.DEFEND))
	inspect_btn.pressed.connect(_on_action_pressed.bind(BattleSimulator.Action.INSPECT))
	boss_btn.pressed.connect(_on_boss_btn_pressed)
	back_map_btn.pressed.connect(_on_back_map_pressed)
	enhance_weapon_btn.pressed.connect(_on_enhance_weapon)
	enhance_armor_btn.pressed.connect(_on_enhance_armor)
	enhance_accessory_btn.pressed.connect(_on_enhance_accessory)
	enhance_weapon_10_btn.pressed.connect(_on_enhance_weapon_10)
	enhance_armor_10_btn.pressed.connect(_on_enhance_armor_10)
	enhance_accessory_10_btn.pressed.connect(_on_enhance_accessory_10)
	upgrade_level_btn.pressed.connect(_on_upgrade_level)
	upgrade_10_btn.pressed.connect(_on_upgrade_10_levels)
	tarot_card1_btn.pressed.connect(_on_tarot_pick.bind(0))
	tarot_card2_btn.pressed.connect(_on_tarot_pick.bind(1))
	tarot_card3_btn.pressed.connect(_on_tarot_pick.bind(2))

# === 战斗逻辑 ===
func _on_action_pressed(action: int) -> void:
	if game_manager.game_over or game_manager.current_monster == null or game_manager.current_monster.is_dead():
		return

	var monster = game_manager.current_monster
	if monster.disabled_action >= 0:
		var names: Dictionary = {BattleSimulator.Action.ATTACK: "攻击", BattleSimulator.Action.DEFEND: "防御", BattleSimulator.Action.INSPECT: "洞察"}
		if action == monster.disabled_action:
			_log("[color=#AA44FF]此回合%s已被[堕落]禁用！[/color]" % names.get(action, ""))
			return
		monster.disabled_action = -1

	var result: Dictionary = game_manager.execute_battle_round(action)
	var action_names: Dictionary = {
		str(BattleSimulator.Action.ATTACK): "[color=#FF8C00]攻击[/color]",
		str(BattleSimulator.Action.DEFEND): "[color=#88AAFF]防御[/color]",
		str(BattleSimulator.Action.INSPECT): "[color=#CC99FF]洞察[/color]",
	}
	_log("【回合%d】%s" % [result.get("round", 0), action_names.get(str(action), "行动")])

	var results: Array = result.get("results", [])
	for r: Dictionary in results:
		match r.get("type", ""):
			"taotie_heal": _log("  [color=#00FF88][饕餮]回复%.0f生命[/color]" % r.get("amount", 0))
			"player_attack":
				var dmg: float = r.get("final_damage", 0)
				var monster_name: String = r.get("monster_name", "怪物")
				_log("  对[%s]造成[color=orange]%.0f[/color]" % [monster_name, dmg])
				if r.get("is_crit", false): _log("  [color=#FF4444][暴击][/color]")
				var ls: float = r.get("life_steal_heal", 0)
				if ls > 0.1:
					_log("  [color=#FF88FF][吸血+%.0f][/color]" % minf(ls, game_manager.get_max_hp() - game_manager.player_current_hp))
			"defend_convert": _log("  [color=#88AAFF][防御]攻击转防御+%.0f[/color]" % r.get("amount", 0))
			"defend_attack":
				var dmg: float = r.get("final_damage", 0)
				var monster_name: String = r.get("monster_name", "怪物")
				_log("  [防御攻击]对[%s]造成[color=orange]%.0f[/color]" % [monster_name, dmg])
				if r.get("is_crit", false): _log("  [color=#FF4444][暴击][/color]")
				var ls: float = r.get("life_steal_heal", 0)
				if ls > 0.1:
					_log("  [color=#FF88FF][吸血+%.0f][/color]" % minf(ls, game_manager.get_max_hp() - game_manager.player_current_hp))
			"inspect_def_loss", "inspect_degrade", "inspect_magician", "inspect_empress": _log("  " + str(r.get("msg", "")))
			"counter":
				var dmg: float = r.get("damage", 0)
				if dmg > 0.01:
					var prefix: String = "[背水×%.1f]" % r.get("beishui_mult", 1.0) if r.get("beishui_mult", 1.0) > 1.01 else ""
					_log("  |[color=#FF6666]%s受到反击%.0f[/color]" % [prefix, dmg])
					game_manager.tarot_system.on_hp_lost(dmg)
				for msg: String in r.get("extra_messages", []):
					if not msg.is_empty(): _log("  " + msg)
			"fenlie_revive": _log("  " + str(r.get("msg", "")))

	if action == BattleSimulator.Action.ATTACK:
		var pope: Dictionary = tarot_system.on_attack_pope(result.get("monster_attack", 0))
		if pope.get("stolen", 0.0) > 0.01: _log(pope.get("msg", ""))
		var emperor: Dictionary = tarot_system.on_attack_emperor(result.get("monster_defense", 0))
		if emperor.get("stolen_def", 0.0) > 0.01: _log(emperor.get("msg", ""))
		
		## 天赋：无法定义 - 攻击时概率退化标签
		if talent_system != null:
			var undefined_result: Dictionary = talent_system.on_attack_undefined()
			if undefined_result.get("triggered", false):
				_log(undefined_result.get("msg", ""))
				## 触发退化效果
				var degrade_result: Dictionary = tag_system.degrade_tags(
					game_manager.current_monster.tags, data_manager, 1.0, 0.0
				)
				if not str(degrade_result.get("msg", "")).is_empty():
					_log("  " + degrade_result.get("msg", ""))

	## 显示玉玉症消息
	if result.has("yuyu_msg"):
		_log("  " + result.get("yuyu_msg", ""))
	
	ui_manager.refresh_hp_bars()
	## 标签可能退化或变异，刷新怪物面板显示
	ui_manager.refresh_monster_panel()

	var winner: String = result.get("winner", "")
	if winner == game_manager.player_stats.display_name:
		_on_victory()
	elif winner != "":
		_handle_defeat_or_revive()

func _handle_defeat_or_revive() -> void:
	if tarot_system.state.sun_revive_available:
		tarot_system.state.sun_revive_available = false
		game_manager.player_current_hp = game_manager.get_max_hp()
		ui_manager.refresh_hp_bars()
		_log("[color=#FFD700][太阳]满血复活(已消耗)[/color]")
	elif tarot_system.check_emperor_revive():
		game_manager.player_current_hp = game_manager.get_max_hp()
		ui_manager.refresh_hp_bars()
		_log("[color=#BF9000][皇帝]满血复活(23%概率)[/color]")
	else:
		_on_defeat()

# === 按钮处理 ===
func _on_boss_btn_pressed() -> void:
	if game_manager.game_over: return
	if not map_system.can_challenge_boss(): return
	if not game_manager.can_challenge_boss(): return
	game_manager.challenge_boss()
	_log("[color=#FF6600]━━━━ ★ Boss战开始 ★ ━━━━[/color]")

func _on_back_map_pressed() -> void:
	if game_manager.game_over: return
	if game_manager.retreat_charges <= 0:
		_log("[color=#FF4444]无法返回！没有回城次数[/color]")
		return
	if not map_system.can_go_back():
		_log("[color=#FF4444]无法返回！已经在第一张地图[/color]")
		return
	if game_manager.go_back_map():
		var map = map_system.get_current_map()
		_log("[color=#88AAFF]← 返回地图：%s（剩余%d次回城）[/color]" % [map.name, game_manager.retreat_charges])
		ui_manager.refresh_all()

# === 胜利/失败处理 ===
func _on_victory() -> void:
	var result: Dictionary = game_manager.handle_victory()
	if result.get("is_boss", false):
		_log("[color=#FFD700]【击败首领】%s +%d金[/color]" % [result.get("monster_name", ""), result.get("gold_gain", 0)])
		if result.get("map_changed", false): 
			_log("[color=#00FFCC]【新地图】%s[/color]" % result.get("new_map_name", ""))
			
			## 天赋：君临天下 - 进入新地图时自动升级
			if talent_system != null and talent_system.on_enter_new_map_king_arrival():
				game_manager.player_stats.level += 1
				game_manager.player_stats.refresh_from_table()
				game_manager.player_current_hp = game_manager.get_max_hp()
				_log("[color=#FFD700]【君临天下】进入新地图，等级提升至Lv.%d！[/color]" % game_manager.player_stats.level)
				
				## 升级装备
				equipment_system.force_level_up(EquipmentData.EquipType.WEAPON)
				equipment_system.force_level_up(EquipmentData.EquipType.ARMOR)
				equipment_system.force_level_up(EquipmentData.EquipType.ACCESSORY)
				_log("[color=#FFD700]【君临天下】所有装备等级+1！[/color]")
			
		elif result.get("game_cleared", false): 
			_log("[color=#FFD700]【游戏通关】击败100级的祂！[/color]")
			_show_victory_screen()
			return
	else:
		_log("[color=#00FF88]【击杀】%s +%d金[/color]" % [result.get("monster_name", ""), result.get("gold_gain", 0)])
	ui_manager.refresh_all()

func _show_victory_screen() -> void:
	## 显示胜利画面
	attack_btn.disabled = true
	defend_btn.disabled = true
	inspect_btn.disabled = true
	boss_btn.disabled = true
	
	var score: int = _calculate_score()
	_log("")
	_log("[color=#FFD700]★★★ 恭喜通关 ★★★[/color]")
	_log("[color=#FFD700]勇者Lv.%d击败了100级的祂！[/color]" % game_manager.player_stats.level)
	_log("[color=#FFD700]击杀:%d 金币:%d 积分:%d[/color]" % [game_manager.total_kills, game_manager.current_gold, score])
	
	game_over_label.text = "★ 通关 ★\n勇者Lv.%d\n击败了100级的祂！\n击杀:%d  金币:%d\n积分:%d" % [
		game_manager.player_stats.level,
		game_manager.total_kills, game_manager.current_gold, score]
	game_over_panel.visible = true
	
	_save_score_history(score)
	await get_tree().create_timer(5.0).timeout
	get_tree().change_scene_to_file("res://scenes/title.tscn")

func _on_defeat() -> void:
	attack_btn.disabled = true
	defend_btn.disabled = true
	inspect_btn.disabled = true
	boss_btn.disabled = true
	_log("")
	_log("[color=#FF0000]【战败】[/color]")
	_log("[color=#FF0000]勇者Lv.%d于%s被%s击败[/color]" % [
		game_manager.player_stats.level, map_system.get_map_display_text(), game_manager.current_monster.display_name])
	_log("[color=#FF0000]击杀:%d 金币:%d[/color]" % [game_manager.total_kills, game_manager.current_gold])

	var score: int = _calculate_score()
	_log("[color=#FFD700]积分:%d[/color]" % score)

	game_over_label.text = "💀 失败 💀\n勇者Lv.%d\n%s\n击杀:%d  金币:%d\n积分:%d" % [
		game_manager.player_stats.level, map_system.get_map_display_text(),
		game_manager.total_kills, game_manager.current_gold, score]
	game_over_panel.visible = true

	_save_score_history(score)
	await get_tree().create_timer(3.0).timeout
	get_tree().change_scene_to_file("res://scenes/title.tscn")

func _calculate_score() -> int:
	var s: int = game_manager.player_stats.level * game_manager.player_stats.level
	s += game_manager.total_kills * 100
	s += int(game_manager.current_gold / 10)
	s += game_manager._endless_loop * 10000
	return s

# === 装备强化 ===
func _on_enhance_weapon() -> void: _try_enhance(EquipmentData.EquipType.WEAPON)
func _on_enhance_armor() -> void: _try_enhance(EquipmentData.EquipType.ARMOR)
func _on_enhance_accessory() -> void: _try_enhance(EquipmentData.EquipType.ACCESSORY)

func _on_enhance_weapon_10() -> void: _try_enhance_10(EquipmentData.EquipType.WEAPON)
func _on_enhance_armor_10() -> void: _try_enhance_10(EquipmentData.EquipType.ARMOR)
func _on_enhance_accessory_10() -> void: _try_enhance_10(EquipmentData.EquipType.ACCESSORY)

func _try_enhance(slot: EquipmentData.EquipType) -> void:
	var result: Dictionary = game_manager.enhance_equipment(slot)
	if not result.get("success", false):
		if result.get("error") == "not_enough_gold":
			_log("[color=#888888]金币不足,需%d金[/color]" % result.get("cost", 0))
		return
	if result.get("old_name", "") != result.get("new_name", ""):
		_log("[color=#FFD700]【进化】%s→%s +%d[/color]" % [result.get("old_name", ""), result.get("new_name", ""), result.get("new_level", 0)])
	else:
		_log("[color=#00FF88]【强化成功】%s +%d[/color]" % [result.get("new_name", ""), result.get("new_level", 0)])
	ui_manager.refresh_all()

func _try_enhance_10(slot: EquipmentData.EquipType) -> void:
	## 简单视为点击10次强化按钮
	for i in range(10):
		_try_enhance(slot)

# === 升级 ===
func _on_upgrade_level() -> void:
	var result: Dictionary = game_manager.upgrade_level()
	if not result.get("success", false):
		if result.get("error") == "not_enough_gold":
			_log("[color=#888888]金币不足,升级需%d金[/color]" % result.get("cost", 0))
		return
	_log("[color=#FFD700]【升级】Lv.%d 血量回满[/color]" % result.get("new_level", 0))
	if result.get("tarot_triggered", false):
		_show_tarot_overlay(result.get("tarot_cards", []))
	else:
		ui_manager.refresh_all()

func _on_upgrade_10_levels() -> void:
	## 简单视为点击10次升级按钮
	for i in range(10):
		_on_upgrade_level()

# === 塔罗牌弹窗 ===
func _show_tarot_overlay(cards: Array) -> void:
	_pending_tarot_cards = cards
	tarot_title.text = "【塔罗牌选择】Lv.%d" % game_manager.player_stats.level
	attack_btn.disabled = true
	defend_btn.disabled = true
	inspect_btn.disabled = true

	var btns: Array[Button] = [tarot_card1_btn, tarot_card2_btn, tarot_card3_btn]
	for i in 3:
		var btn: Button = btns[i]
		if i < cards.size():
			var c = cards[i]
			btn.visible = true
			btn.text = "【%s】\n%s" % [tarot_system.get_card_name(c), tarot_system.get_card_desc(c)]
		else:
			btn.visible = false
	tarot_overlay.visible = true

func _on_tarot_pick(index: int) -> void:
	if _pending_tarot_cards.is_empty(): return
	if index >= _pending_tarot_cards.size(): return

	var chosen = _pending_tarot_cards[index]
	var gained: Array = tarot_system.pick_card(chosen, equipment_system)

	tarot_overlay.visible = false
	attack_btn.disabled = game_manager.game_over
	defend_btn.disabled = game_manager.game_over
	inspect_btn.disabled = game_manager.game_over
	_pending_tarot_cards.clear()

	for c in gained:
		_log("[color=#FFD700]【获得塔罗】%s:%s[/color]" % [tarot_system.get_card_name(c), tarot_system.get_card_desc(c)])

	if TarotSystem.TarotCard.THE_DEVIL in gained:
		var devil_hp: float = tarot_system.get_param("devil_hp", int(TarotSystem.TarotCard.THE_DEVIL))
		if devil_hp <= 0.0: devil_hp = 1000.0
		game_manager.player_current_hp = minf(game_manager.player_current_hp + devil_hp, game_manager.get_max_hp())
		_log("[color=#AA44FF][恶魔]+%.0f血[/color]" % devil_hp)

	ui_manager.refresh_all()

# === 工具方法 ===
func _log(text: String) -> void:
	battle_log.append_text(text + "\n")
	battle_log.scroll_to_line(battle_log.get_line_count() - 1)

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

	var record: Dictionary = {
		"score": score,
		"level": game_manager.player_stats.level,
		"kills": game_manager.total_kills,
		"gold": game_manager.current_gold,
		"endless_loop": game_manager._endless_loop,
		"map": map_system.get_map_display_text(),
		"timestamp": Time.get_datetime_string_from_system(),
	}
	history.append(record)
	if history.size() > 50:
		history = history.slice(history.size() - 50, history.size())

	var file2: FileAccess = FileAccess.open(save_path, FileAccess.WRITE)
	if file2 != null:
		file2.store_string(JSON.stringify(history, "\t"))
		file2.close()

func _sync_configs_from_excel() -> void:
	var project_root: String = ProjectSettings.globalize_path("res://")
	var script_path: String = project_root.path_join("tools/generate_game_configs.py")
	if not FileAccess.file_exists(script_path): return

	var python_candidates: Array[String] = [
		"C:/Users/Roxy/AppData/Local/Programs/Python/Python313/python.exe",
		"python", "python3", "C:/Python313/python.exe", "C:/Python312/python.exe", "C:/Python311/python.exe",
	]
	var output: Array = []
	var exit_code: int = -1

	for py in python_candidates:
		output.clear()
		exit_code = OS.execute(py, [script_path], output, true)
		if exit_code != -1: break

	if exit_code == -1:
		push_warning("[ConfigSync] 找不到 Python 解释器，跳过自动同步")
	elif exit_code != 0:
		push_error("[ConfigSync] 执行失败（exit=%d）" % exit_code)
	else:
		print("[ConfigSync] 配表同步完成")

# === 天赋选择弹窗 ===
func _show_talent_selection() -> void:
	## 初始化TalentSystem
	talent_system.init(data_manager)
	
	## Roll 3个天赋
	_pending_talents = talent_system.roll_talents()
	
	## 显示弹窗
	talent_title.text = "【选择天赋】(最多选2个)"
	attack_btn.disabled = true
	defend_btn.disabled = true
	inspect_btn.disabled = true
	
	var btns: Array[Button] = [talent1_btn, talent2_btn, talent3_btn]
	for i in 3:
		var btn: Button = btns[i]
		## 断开之前的连接（避免重复）
		if btn.pressed.is_connected(_on_talent_toggle):
			btn.pressed.disconnect(_on_talent_toggle)
		
		if i < _pending_talents.size():
			var t = _pending_talents[i]
			btn.visible = true
			var quality_color: String = "#CCCCCC"
			match t.quality:
				0: quality_color = "#CCCCCC"  ## 白
				1: quality_color = "#4488FF"  ## 蓝
				2: quality_color = "#FFD700"  ## 金
			btn.text = "【%s】%s\n%s" % [t.quality_name, t.name, t.desc]
			## 使用BBCode颜色
			btn.set_meta("selected", false)
			btn.set_meta("talent_index", i)
			btn.modulate = Color(1, 1, 1)
			btn.pressed.connect(_on_talent_toggle.bind(i))
		else:
			btn.visible = false
	
	## 重roll按钮 - 断开之前的连接
	if reroll_btn.pressed.is_connected(_on_talent_reroll):
		reroll_btn.pressed.disconnect(_on_talent_reroll)
	if reroll_btn.pressed.is_connected(_on_talent_confirm):
		reroll_btn.pressed.disconnect(_on_talent_confirm)
	
	reroll_btn.visible = true
	reroll_btn.text = "重Roll"
	reroll_btn.pressed.connect(_on_talent_reroll, CONNECT_ONE_SHOT)
	
	talent_overlay.visible = true

var _selected_talent_indices: Array[int] = []

func _on_talent_toggle(index: int) -> void:
	var btns: Array[Button] = [talent1_btn, talent2_btn, talent3_btn]
	var btn: Button = btns[index]
	var is_selected: bool = btn.get_meta("selected", false)
	
	if is_selected:
		## 取消选择
		btn.set_meta("selected", false)
		_selected_talent_indices.erase(index)
		btn.modulate = Color(1, 1, 1)
	else:
		## 选择（最多2个）
		if _selected_talent_indices.size() >= 2:
			_log("[color=#FF4444]最多只能选择2个天赋[/color]")
			return
		btn.set_meta("selected", true)
		_selected_talent_indices.append(index)
		btn.modulate = Color(0.7, 1, 0.7)  ## 绿色高亮
	
	## 更新确认按钮状态
	_update_talent_confirm_btn()

func _update_talent_confirm_btn() -> void:
	## 当选择了至少1个天赋时，显示确认按钮
	## 这里我们重用reroll_btn作为确认按钮
	if _selected_talent_indices.size() > 0:
		reroll_btn.text = "确认选择 (%d/2)" % _selected_talent_indices.size()
		reroll_btn.pressed.disconnect(_on_talent_reroll)
		if not reroll_btn.pressed.is_connected(_on_talent_confirm):
			reroll_btn.pressed.connect(_on_talent_confirm, CONNECT_ONE_SHOT)
	else:
		reroll_btn.text = "重Roll"
		reroll_btn.pressed.disconnect(_on_talent_confirm)
		if not reroll_btn.pressed.is_connected(_on_talent_reroll):
			reroll_btn.pressed.connect(_on_talent_reroll, CONNECT_ONE_SHOT)

func _on_talent_reroll() -> void:
	## 重新Roll天赋
	_pending_talents = talent_system.roll_talents()
	_selected_talent_indices.clear()
	
	var btns: Array[Button] = [talent1_btn, talent2_btn, talent3_btn]
	for i in 3:
		var btn: Button = btns[i]
		if i < _pending_talents.size():
			var t = _pending_talents[i]
			btn.visible = true
			btn.text = "【%s】%s\n%s" % [t.quality_name, t.name, t.desc]
			btn.set_meta("selected", false)
			btn.modulate = Color(1, 1, 1)
		else:
			btn.visible = false
	
	## 重置按钮状态
	reroll_btn.text = "重Roll"
	if reroll_btn.pressed.is_connected(_on_talent_confirm):
		reroll_btn.pressed.disconnect(_on_talent_confirm)
	if not reroll_btn.pressed.is_connected(_on_talent_reroll):
		reroll_btn.pressed.connect(_on_talent_reroll, CONNECT_ONE_SHOT)

func _on_talent_confirm() -> void:
	if _selected_talent_indices.is_empty():
		return
	
	## 确认选择天赋
	talent_system.confirm_talents(_pending_talents, _selected_talent_indices)
	
	## 关闭弹窗
	talent_overlay.visible = false
	attack_btn.disabled = game_manager.game_over
	defend_btn.disabled = game_manager.game_over
	inspect_btn.disabled = game_manager.game_over
	
	## 显示获得的天赋
	for idx in _selected_talent_indices:
		var t = _pending_talents[idx]
		_log("[color=#FFD700]【获得天赋】[%s]%s: %s[/color]" % [t.quality_name, t.name, t.desc])
	
	## 处理命定之人：开局获得塔罗牌
	var starting_tarot: int = talent_system.get_starting_tarot_count()
	if starting_tarot > 0:
		var cards: Array = tarot_system.draw_cards(starting_tarot)
		for c in cards:
			tarot_system.pick_card(c, equipment_system)
			_log("[color=#FFD700]【命定之人】获得塔罗牌: %s[/color]" % tarot_system.get_card_name(c))
	
	## 获得天赋后刷新回城次数（穿越者天赋）
	game_manager._refresh_retreat_charges()
	
	## 清理
	_pending_talents.clear()
	_selected_talent_indices.clear()
	
	ui_manager.refresh_all()
