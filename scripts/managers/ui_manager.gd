## UI管理器
## 职责：管理所有UI刷新，与GameManager通过信号通信
class_name UIManager
extends Control

# ─────────────────────────────────────────────
# UI节点引用
# ─────────────────────────────────────────────

# 标题栏
@onready var gold_label: Label
@onready var kill_label: Label
@onready var map_label: Label

# 左侧面板 - 角色
@onready var player_info: Label
@onready var player_stats_rtl: RichTextLabel
@onready var player_hp_bar: ProgressBar
@onready var player_hp_text: Label

# 右侧面板 - 怪物
@onready var monster_info: Label
@onready var monster_stats_rtl: RichTextLabel
@onready var monster_hp_bar: ProgressBar
@onready var monster_hp_text: Label
@onready var monster_tags_rtl: RichTextLabel
@onready var boss_btn: Button
@onready var back_map_btn: Button
@onready var map_progress_label: Label

# 中间面板 - 战斗日志
@onready var battle_log: RichTextLabel

# 底部面板 - 装备
@onready var weapon_info_rtl: RichTextLabel
@onready var armor_info_rtl: RichTextLabel
@onready var accessory_info_rtl: RichTextLabel
@onready var upgrade_info_rtl: RichTextLabel
@onready var enhance_weapon_btn: Button
@onready var enhance_armor_btn: Button
@onready var enhance_accessory_btn: Button
@onready var upgrade_level_btn: Button

# 底部面板 - 塔罗牌
@onready var tarot_panel_rtl: RichTextLabel

# 底部面板 - 操作按钮
@onready var attack_btn: Button
@onready var defend_btn: Button
@onready var inspect_btn: Button

# 弹窗
@onready var game_over_panel: PanelContainer
@onready var game_over_label: Label
@onready var tarot_overlay: PanelContainer
@onready var tarot_title: Label
@onready var tarot_card1_btn: Button
@onready var tarot_card2_btn: Button
@onready var tarot_card3_btn: Button

# ─────────────────────────────────────────────
# 系统引用
# ─────────────────────────────────────────────
var game_manager: GameManager
var equipment_system: EquipmentSystem
var map_system: MapSystem
var tarot_system: TarotSystem
var tag_system: TagSystem
var talent_system: TalentSystem
var data_manager: DataManager

# ─────────────────────────────────────────────
# 初始化
# ─────────────────────────────────────────────
func init_nodes(root: Control) -> void:
	## 标题栏
	gold_label = root.get_node("MainContainer/HeaderBar/GoldLabel")
	kill_label = root.get_node("MainContainer/HeaderBar/KillLabel")
	map_label = root.get_node("MainContainer/HeaderBar/MapLabel")
	
	## 左侧面板
	player_info = root.get_node("MainContainer/TopSection/PlayerPanel/VBox/PlayerInfo")
	player_stats_rtl = root.get_node("MainContainer/TopSection/PlayerPanel/VBox/PlayerStats")
	player_hp_bar = root.get_node("MainContainer/TopSection/PlayerPanel/VBox/HpBar")
	player_hp_text = root.get_node("MainContainer/TopSection/PlayerPanel/VBox/HpText")
	
	## 右侧面板
	monster_info = root.get_node("MainContainer/TopSection/MonsterPanel/VBox/MonsterInfo")
	monster_stats_rtl = root.get_node("MainContainer/TopSection/MonsterPanel/VBox/MonsterStats")
	monster_hp_bar = root.get_node("MainContainer/TopSection/MonsterPanel/VBox/HpBar")
	monster_hp_text = root.get_node("MainContainer/TopSection/MonsterPanel/VBox/HpText")
	monster_tags_rtl = root.get_node("MainContainer/TopSection/MonsterPanel/VBox/TagsLabel")
	boss_btn = root.get_node("MainContainer/TopSection/MonsterPanel/VBox/BossBtn")
	back_map_btn = root.get_node("MainContainer/TopSection/MonsterPanel/VBox/BackMapBtn")
	map_progress_label = root.get_node("MainContainer/TopSection/MonsterPanel/VBox/MapProgress")
	
	## 战斗日志
	battle_log = root.get_node("MainContainer/TopSection/BattlePanel/VBox/BattleLog")
	
	## 装备区域
	weapon_info_rtl = root.get_node("MainContainer/BottomSection/EquipmentPanel/VBox/EquipmentGrid/WeaponInfo")
	armor_info_rtl = root.get_node("MainContainer/BottomSection/EquipmentPanel/VBox/EquipmentGrid/ArmorInfo")
	accessory_info_rtl = root.get_node("MainContainer/BottomSection/EquipmentPanel/VBox/EquipmentGrid/AccessoryInfo")
	upgrade_info_rtl = root.get_node("MainContainer/BottomSection/EquipmentPanel/VBox/UpgradeRow/UpgradeInfo")
	enhance_weapon_btn = root.get_node("MainContainer/BottomSection/EquipmentPanel/VBox/EquipmentGrid/EnhanceWeaponBtn")
	enhance_armor_btn = root.get_node("MainContainer/BottomSection/EquipmentPanel/VBox/EquipmentGrid/EnhanceArmorBtn")
	enhance_accessory_btn = root.get_node("MainContainer/BottomSection/EquipmentPanel/VBox/EquipmentGrid/EnhanceAccessoryBtn")
	upgrade_level_btn = root.get_node("MainContainer/BottomSection/EquipmentPanel/VBox/UpgradeRow/UpgradeLevelBtn")
	
	## 塔罗牌
	tarot_panel_rtl = root.get_node("MainContainer/BottomSection/TarotPanel/VBox/TarotContent")
	
	## 操作按钮
	attack_btn = root.get_node("MainContainer/ActionSection/AttackBtn")
	defend_btn = root.get_node("MainContainer/ActionSection/DefendBtn")
	inspect_btn = root.get_node("MainContainer/ActionSection/InspectBtn")
	
	## 弹窗
	game_over_panel = root.get_node("MainContainer/GameOverOverlay")
	game_over_label = root.get_node("MainContainer/GameOverOverlay/CenterBox/GameOverLabel")
	tarot_overlay = root.get_node("TarotOverlay")
	tarot_title = root.get_node("TarotOverlay/Center/VBox/Title")
	tarot_card1_btn = root.get_node("TarotOverlay/Center/VBox/CardsBox/Card1")
	tarot_card2_btn = root.get_node("TarotOverlay/Center/VBox/CardsBox/Card2")
	tarot_card3_btn = root.get_node("TarotOverlay/Center/VBox/CardsBox/Card3")

func init_systems(gm: GameManager, es: EquipmentSystem, ms: MapSystem, ts: TarotSystem, tgs: TagSystem, tls: TalentSystem, dm: DataManager) -> void:
	game_manager = gm
	equipment_system = es
	map_system = ms
	tarot_system = ts
	tag_system = tgs
	talent_system = tls
	data_manager = dm
	
	## 连接GameManager信号
	gm.gold_changed.connect(_on_gold_changed)
	gm.kills_changed.connect(_on_kills_changed)
	gm.hp_changed.connect(_on_hp_changed)
	gm.monster_changed.connect(_on_monster_changed)
	gm.game_over_triggered.connect(_on_game_over)

# ─────────────────────────────────────────────
# 信号处理
# ─────────────────────────────────────────────
func _on_gold_changed(new_amount: int) -> void:
	gold_label.text = "金:%d" % new_amount
	refresh_equipment_buttons()

func _on_kills_changed(new_count: int) -> void:
	kill_label.text = "杀:%d" % new_count

func _on_hp_changed(current: float, maximum: float) -> void:
	player_hp_bar.max_value = maximum
	player_hp_bar.value = current
	player_hp_text.text = "%.0f/%.0f" % [current, maximum]
	## 同时刷新怪物HP条（因为战斗后两者都可能变化）
	if game_manager.current_monster != null:
		monster_hp_bar.max_value = game_manager.current_monster.hp
		monster_hp_bar.value = game_manager.current_monster.current_hp
		monster_hp_text.text = "%.0f/%.0f" % [game_manager.current_monster.current_hp, game_manager.current_monster.hp]

func _on_monster_changed(monster: MonsterData) -> void:
	refresh_monster_panel()

func _on_game_over(won: bool, stats: Dictionary) -> void:
	if not won:
		game_over_label.text = "【战败】\n勇者Lv.%d\n%s\n击杀:%d 金币:%d\n积分:%d" % [
			stats.level, stats.map, stats.kills, stats.gold, stats.score
		]
		game_over_panel.visible = true
		set_action_buttons_disabled(true)

# ─────────────────────────────────────────────
# 全量刷新
# ─────────────────────────────────────────────
func refresh_all() -> void:
	refresh_title()
	refresh_player_panel()
	refresh_monster_panel()
	refresh_equipment_panel()
	refresh_map_panel()
	refresh_tarot_panel()
	refresh_hp_bars()

func refresh_title() -> void:
	gold_label.text = "金:%d" % game_manager.current_gold
	kill_label.text = "杀:%d" % game_manager.total_kills
	var map_text: String = map_system.get_map_display_text()
	if game_manager._endless_loop > 0:
		map_text += " 无尽×%d" % game_manager._endless_loop
	map_label.text = map_text

func refresh_hp_bars() -> void:
	var max_hp: float = game_manager.get_max_hp()
	player_hp_bar.max_value = max_hp
	player_hp_bar.value = game_manager.player_current_hp
	player_hp_text.text = "%.0f/%.0f" % [game_manager.player_current_hp, max_hp]
	
	if game_manager.current_monster != null:
		monster_hp_bar.max_value = game_manager.current_monster.hp
		monster_hp_bar.value = game_manager.current_monster.current_hp
		monster_hp_text.text = "%.0f/%.0f" % [game_manager.current_monster.current_hp, game_manager.current_monster.hp]

# ─────────────────────────────────────────────
# 角色面板刷新
# ─────────────────────────────────────────────
func refresh_player_panel() -> void:
	var stats: CharacterStats = game_manager.player_stats
	
	player_info.text = "Lv.%d 战力:%d" % [stats.level, stats.get_power()]
	
	var ea: float = equipment_system.get_total_attack_bonus()
	var ed: float = equipment_system.get_total_defense_bonus()
	var ecr: float = equipment_system.get_total_crit_rate_bonus()
	var ecd: float = equipment_system.get_total_crit_damage_bonus()
	var els: float = equipment_system.get_total_life_steal_pct()
	
	## 获取天赋加成
	var talent_atk_bonus: float = 0.0
	var talent_def_bonus: float = 0.0
	var talent_hp_bonus: float = 0.0
	var talent_cr_bonus: float = 0.0
	var talent_cd_bonus: float = 0.0
	if talent_system != null:
		talent_atk_bonus = talent_system.get_bonus_attack(stats.get_total_attack(), game_manager._get_weapon_level())
		talent_def_bonus = talent_system.get_bonus_defense(stats.get_total_defense(), game_manager._get_armor_level())
		talent_hp_bonus = talent_system.get_bonus_hp()
		talent_cr_bonus = talent_system.get_bonus_crit_rate()
		talent_cd_bonus = talent_system.get_bonus_crit_dmg()
	
	var raw_cr: float = stats.get_crit_rate() + ecr + talent_cr_bonus
	var cap: float = stats.max_crit_rate
	var display_cr: float = minf(raw_cr, cap)
	var overflow_cr: float = maxf(raw_cr - cap, 0.0)
	var total_cd: float = stats.get_crit_damage() + ecd + talent_cd_bonus + overflow_cr * stats.overflow_crit_to_crit_dmg
	var total_ls: float = els + stats.tarot_bonus_life_steal
	
	var t: String = ""
	var total_atk: float = stats.get_total_attack() + ea + talent_atk_bonus
	t += "攻:[color=#FF8C00]%.1f[/color]" % total_atk
	if stats.tarot_bonus_attack > 0.0:
		t += "[color=#FFD700](塔+%.1f)[/color]" % stats.tarot_bonus_attack
	if talent_atk_bonus > 0:
		t += "[color=#FF66FF](天+%.1f)[/color]" % talent_atk_bonus
	elif ea > 0 and talent_atk_bonus <= 0:
		t += "[color=#00FF88](+%.1f)[/color]" % ea
	t += "\n"
	
	var total_hp: float = game_manager.get_max_hp()
	t += "血:[color=#00FF88]%.0f[/color] " % total_hp
	if talent_hp_bonus > 0:
		t += "[color=#FF66FF](天+%.0f)[/color] " % talent_hp_bonus
	
	var total_def: float = stats.get_total_defense() + ed + talent_def_bonus
	t += "防:[color=#88AAFF]%.1f[/color]" % total_def
	if talent_def_bonus > 0:
		t += "[color=#FF66FF](天+%.1f)[/color]" % talent_def_bonus
	t += "\n"
	
	if tarot_system.has_devil():
		t += "暴:0%[恶魔]"
	else:
		t += "暴:[color=#FFFF00]%.1f%%[/color]" % (display_cr * 100)
		if overflow_cr > 0:
			t += "[color=#FF6666](溢%.1f%%)[/color]" % (overflow_cr * 100)
	t += " 暴伤:[color=#FF6666]%.0f%%[/color]" % (total_cd * 100)
	if total_ls > 0:
		t += "\n吸血:[color=#FF88FF]%.0f%%[/color]" % (total_ls * 100)
	
	player_stats_rtl.text = t

# ─────────────────────────────────────────────
# 怪物面板刷新
# ─────────────────────────────────────────────
func refresh_monster_panel() -> void:
	var monster: MonsterData = game_manager.current_monster
	if monster == null:
		return
	
	var prefix: String = "【首领】" if monster.is_boss else ""
	monster_info.text = "%s%s Lv.%d" % [prefix, monster.display_name, monster.level]
	
	var ignore_pts: float = equipment_system.get_total_ignore_def_points() + tarot_system.get_total_bonus_ignore_def()
	var eff_def: float = maxf(monster.defense - ignore_pts, 0.0)
	var qiangyu_hp_mult: float = tag_system.calc_qiangyu_hp_mult(monster.tags)
	var display_max_hp: float = monster.hp * qiangyu_hp_mult
	
	var t: String = ""
	t += "攻:[color=#FF8C00]%.1f[/color]  无视:[color=#FF6666]%d[/color]\n" % [monster.attack, monster.get_ignore_def()]
	t += "防:[color=#88AAFF]%.1f[/color]" % monster.defense
	if ignore_pts > 0:
		t += "[color=#A335EE](有%.1f,无视%.0f)[/color]" % [eff_def, ignore_pts]
	t += "\n血:[color=#00FF88]%.0f/%.0f[/color]" % [monster.current_hp, display_max_hp]
	monster_stats_rtl.text = t
	
	monster_tags_rtl.text = tag_system.get_tags_bbcode(monster.tags)
	
	monster_hp_bar.max_value = monster.hp
	monster_hp_bar.value = monster.current_hp
	monster_hp_text.text = "%.0f/%.0f" % [monster.current_hp, monster.hp]

# ─────────────────────────────────────────────
# 装备面板刷新
# ─────────────────────────────────────────────
func refresh_equipment_panel() -> void:
	weapon_info_rtl.text = _get_equip_bbcode(EquipmentData.EquipType.WEAPON)
	armor_info_rtl.text = _get_equip_bbcode(EquipmentData.EquipType.ARMOR)
	accessory_info_rtl.text = _get_equip_bbcode(EquipmentData.EquipType.ACCESSORY)
	
	_update_enhance_button(enhance_weapon_btn, EquipmentData.EquipType.WEAPON)
	_update_enhance_button(enhance_armor_btn, EquipmentData.EquipType.ARMOR)
	_update_enhance_button(enhance_accessory_btn, EquipmentData.EquipType.ACCESSORY)
	
	var cost: int = data_manager.get_level_up_cost(game_manager.player_stats.level)
	var upgrade_text: String = ""
	if game_manager.player_stats.level >= game_manager.player_stats.max_level:
		upgrade_text = "[color=#888888]已达最高Lv.%d[/color]" % game_manager.player_stats.max_level
	else:
		upgrade_text = "[color=#FFD700]升级Lv.%d[/color] 需[color=#FFD700]%d金[/color]" % [game_manager.player_stats.level + 1, cost]
	upgrade_info_rtl.text = upgrade_text
	
	upgrade_level_btn.text = "升级"
	upgrade_level_btn.disabled = game_manager.player_stats.level >= game_manager.player_stats.max_level or game_manager.current_gold < cost or game_manager.game_over

func _get_equip_bbcode(slot: EquipmentData.EquipType) -> String:
	var equip: EquipmentData = equipment_system.equipped_items.get(slot)
	if equip == null:
		match slot:
			EquipmentData.EquipType.WEAPON:
				return "[color=#666666][无武器][/color]"
			EquipmentData.EquipType.ARMOR:
				return "[color=#666666][无护甲][/color]"
			EquipmentData.EquipType.ACCESSORY:
				return "[color=#666666][无饰品][/color]"
		return "[color=#666666]无[/color]"
	return equip.get_summary()

func _update_enhance_button(btn: Button, slot: EquipmentData.EquipType) -> void:
	var equip: EquipmentData = equipment_system.equipped_items.get(slot)
	if equip == null:
		btn.text = "强化"
		btn.disabled = true
		return
	
	## 魔法少女天赋：禁用武器升级
	if slot == EquipmentData.EquipType.WEAPON and talent_system != null and talent_system.should_hide_weapon_upgrade():
		btn.text = "[魔法少女]"
		btn.disabled = true
		return
	
	var cost: int = equipment_system.get_enhance_cost(slot)
	var rate: float = equipment_system.get_enhance_success_rate(slot)
	var fails: int = equipment_system._consecutive_fails.get(slot, 0)
	var rate_str: String = "%.0f%%" % rate
	if fails > 0:
		rate_str += "+%d%%" % fails
	btn.text = "+%d→+%d %d金 %s" % [equip.enhance_level, equip.enhance_level + 1, cost, rate_str]
	btn.disabled = equip.enhance_level >= equip.max_enhance_level or game_manager.current_gold < cost or game_manager.game_over

func refresh_equipment_buttons() -> void:
	_update_enhance_button(enhance_weapon_btn, EquipmentData.EquipType.WEAPON)
	_update_enhance_button(enhance_armor_btn, EquipmentData.EquipType.ARMOR)
	_update_enhance_button(enhance_accessory_btn, EquipmentData.EquipType.ACCESSORY)
	
	var cost: int = data_manager.get_level_up_cost(game_manager.player_stats.level)
	upgrade_level_btn.disabled = game_manager.player_stats.level >= game_manager.player_stats.max_level or game_manager.current_gold < cost or game_manager.game_over

# ─────────────────────────────────────────────
# 地图面板刷新
# ─────────────────────────────────────────────
func refresh_map_panel() -> void:
	map_progress_label.text = map_system.get_progress_text()
	
	var boss_lv: int = map_system.get_boss_level()
	boss_btn.visible = game_manager.can_challenge_boss()
	boss_btn.text = "[ 挑战首领Lv.%d ]" % boss_lv
	
	## 返回地图按钮：只要有回城次数就显示（包括塔罗牌和天赋）
	var total_charges: int = game_manager.retreat_charges
	back_map_btn.visible = total_charges > 0
	back_map_btn.text = "[ 返回地图(%d次) ]" % total_charges
	## 在第一张地图时禁用，但显示提示
	if not map_system.can_go_back():
		back_map_btn.disabled = true
		back_map_btn.text = "[ 返回地图(%d次) - 已在第一张 ]" % total_charges
	else:
		back_map_btn.disabled = game_manager.game_over

# ─────────────────────────────────────────────
# 塔罗牌面板刷新
# ─────────────────────────────────────────────
func refresh_tarot_panel() -> void:
	var text: String = ""
	
	## 显示天赋（如果有）
	if talent_system != null and not talent_system.state.selected_talents.is_empty():
		text += "[color=#FFD700]【天赋】[/color]\n"
		text += talent_system.get_selected_summary() + "\n\n"
	
	## 显示塔罗牌
	if tarot_system.owned_cards.is_empty():
		text += "[color=#666666]未获得塔罗牌[/color]"
	else:
		var ctx: Dictionary = {
			"max_hp": game_manager.get_max_hp(),
			"current_hp": game_manager.player_current_hp,
			"total_defense": game_manager.get_total_defense(),
			"accessory_level": _get_accessory_level(),
			"current_gold": game_manager.current_gold,
			"total_crit_dmg": _get_total_crit_dmg_raw(),
		}
		text += "[color=#CC99FF]【塔罗牌】持有%d张[/color]\n" % tarot_system.owned_cards.size()
		text += tarot_system.get_owned_detail_bbcode(ctx)
	
	tarot_panel_rtl.text = text

func _get_accessory_level() -> int:
	var acc: EquipmentData = equipment_system.equipped_items.get(EquipmentData.EquipType.ACCESSORY)
	return 0 if acc == null else acc.enhance_level

func _get_total_crit_dmg_raw() -> float:
	var ecd: float = equipment_system.get_total_crit_damage_bonus()
	var raw_cr: float = game_manager.player_stats.get_crit_rate() + equipment_system.get_total_crit_rate_bonus() + tarot_system.get_total_bonus_crit_rate_pct() / 100.0
	var overflow_cr: float = maxf(raw_cr - game_manager.player_stats.max_crit_rate, 0.0)
	var overflow_cd: float = overflow_cr * game_manager.player_stats.overflow_crit_to_crit_dmg
	return game_manager.player_stats.get_crit_damage() + ecd + tarot_system.get_total_bonus_crit_dmg_pct() / 100.0 + overflow_cd

# ─────────────────────────────────────────────
# 战斗日志
# ─────────────────────────────────────────────
func log_battle(text: String) -> void:
	battle_log.append_text(text + "\n")
	battle_log.scroll_to_line(battle_log.get_line_count() - 1)

func clear_battle_log() -> void:
	battle_log.clear()

# ─────────────────────────────────────────────
# 塔罗牌弹窗
# ─────────────────────────────────────────────
func show_tarot_overlay(cards: Array, level: int) -> void:
	tarot_title.text = "【塔罗牌选择】Lv.%d" % level
	set_action_buttons_disabled(true)
	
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

func hide_tarot_overlay() -> void:
	tarot_overlay.visible = false
	set_action_buttons_disabled(game_manager.game_over)

# ─────────────────────────────────────────────
# 按钮控制
# ─────────────────────────────────────────────
func set_action_buttons_disabled(disabled: bool) -> void:
	attack_btn.disabled = disabled
	defend_btn.disabled = disabled
	inspect_btn.disabled = disabled

func get_tarot_card_buttons() -> Array[Button]:
	return [tarot_card1_btn, tarot_card2_btn, tarot_card3_btn]
