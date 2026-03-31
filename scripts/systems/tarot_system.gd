## 塔罗牌系统
## 职责: 管理19张塔罗牌的获取、效果计算和状态管理
## 所有状态通过 TarotState 集中管理，支持序列化保存/加载

class_name TarotSystem
extends Node

# ─────────────────────────────────────────────
# 牌的定义（枚举 ID 与配表 id 字段一一对应）
# ─────────────────────────────────────────────
enum TarotCard {
	THE_LOVERS    = 1,
	THE_CHARIOT   = 2,
	DEATH         = 3,
	THE_HANGED    = 4,
	JUDGEMENT     = 5,
	WHEEL         = 6,
	THE_HIEROPHANT= 7,
	THE_MOON      = 8,
	THE_SUN       = 9,
	THE_STAR      = 10,
	STRENGTH      = 11,
	JUSTICE       = 12,
	THE_WORLD     = 13,
	THE_DEVIL     = 14,
	THE_FOOL      = 15,
	THE_HIGH_PRIESTESS = 16,
	THE_EMPEROR   = 17,
	THE_MAGICIAN  = 18,
	THE_EMPRESS   = 19,
}

const TRIGGER_LEVELS: Array[int] = [2, 20, 50]

# ─────────────────────────────────────────────
# 配表数据
# ─────────────────────────────────────────────
var _card_data: Dictionary = {}
var _extra_params: Dictionary = {}

# ─────────────────────────────────────────────
# 运行时状态（集中管理）
# ─────────────────────────────────────────────
var state: TarotState = TarotState.new()
var owned_cards: Array[TarotCard] = []

## 静态加成（由持有的牌直接提供）
var bonus_attack: float = 0.0
var bonus_hp: float = 0.0
var bonus_crit_dmg_pct: float = 0.0
var bonus_ignore_def: float = 0.0
var bonus_crit_rate_pct: float = 0.0
var bonus_life_steal_pct: float = 0.0

## 世界牌一次性加成（用于UI显示）
var _world_bonus_attack: float = 0.0
var _world_bonus_hp: float = 0.0

## 教皇保底触发标志
var pope_pity_triggered: bool = false

# ─────────────────────────────────────────────
# 初始化
# ─────────────────────────────────────────────
func load_from_config(cfg: Dictionary) -> void:
	_card_data.clear()
	_extra_params.clear()
	state.reset()
	owned_cards.clear()
	_reset_static_bonuses()

	var cards: Array = cfg.get("cards", [])
	for c: Dictionary in cards:
		var cid: int = int(c.get("id", 0))
		if cid <= 0: continue
		_card_data[cid] = {
			"name": str(c.get("name", "未知")),
			"desc_template": str(c.get("desc_template", "")),
			"hint_template": str(c.get("hint_template", "")),
			"params": c.get("params", {}),
		}

	var ep: Dictionary = cfg.get("extra_params", {})
	for k: String in ep.keys():
		_extra_params[k] = float(ep[k])

	if _card_data.is_empty():
		push_warning("[TarotSystem] 配置为空，使用默认值")
		_fill_builtin_defaults()

func _reset_static_bonuses() -> void:
	bonus_attack = 0.0
	bonus_hp = 0.0
	bonus_crit_dmg_pct = 0.0
	bonus_ignore_def = 0.0
	bonus_crit_rate_pct = 0.0
	bonus_life_steal_pct = 0.0
	_world_bonus_attack = 0.0
	_world_bonus_hp = 0.0

func _fill_builtin_defaults() -> void:
	var defaults = [
		[1, "恋人", "金币×{gold_pct_mult}", {"gold_pct_mult": 1.3}],
		[2, "战车", "吸血+{chariot_steal}%", {"chariot_steal": 10.0, "chariot_lost_pct": 1.0}],
		[3, "死神", "击杀+武器等级攻击", {}],
		[4, "倒吊人", "击杀+{hanged_hp_mult}×护甲等级生命", {"hanged_hp_mult": 10.0}],
		[5, "审判", "击杀+护甲等级%爆伤", {}],
		[6, "命运之轮", "强化失败+属性", {"wheel_atk": 1.0, "wheel_hp": 10.0, "wheel_cd": 1.0, "wheel_ignore": 1.0}],
		[7, "教皇", "{pope_rate}%窃取{pope_steal_pct}%攻击", {"pope_rate": 10.0, "pope_steal_pct": 1.0, "pope_pity": 14.0}],
		[8, "月亮", "防御×{moon_def_pct}%→攻击", {"moon_def_pct": 10.0}],
		[9, "太阳", "死亡满血复活(一次)", {}],
		[10, "星星", "额外获得{star_count}张牌", {"star_count": 2.0}],
		[11, "力量", "爆伤%×{strength_cd_mult}→攻击", {"strength_cd_mult": 100.0}],
		[12, "正义", "每损失{justice_per_hp}HP+1攻", {"justice_per_hp": 100.0}],
		[13, "世界", "+{world_cr}%暴击/{world_cd}%爆伤/{world_atk}攻/{world_hp}血", {"world_cr": 10.0, "world_cd": 20.0, "world_atk": 30.0, "world_hp": 400.0}],
		[14, "恶魔", "暴击率=0,饰品等级×{devil_atk_per_lv}攻", {"devil_hp": 1000.0, "devil_atk_per_lv": 10.0, "devil_ls_per_lv": 1.0}],
		[15, "愚者", "金币×{fool_gold_pct}%→攻击", {"fool_gold_pct": 1.0}],
		[16, "女祭司", "{high_priestess_charges}次回城", {"high_priestess_charges": 3.0}],
		[17, "皇帝", "{emperor_charges}次回城/{emperor_revive_pct}%复活", {"emperor_charges": 1.0, "emperor_revive_pct": 23.0, "emperor_steal_pct": 23.0, "emperor_steal_def": 1.0}],
		[18, "魔术师", "洞察造成暴击伤害", {"magician_dmg_pct": 50.0, "magician_degrade_mult": 2.0}],
		[19, "皇后", "洞察掠夺防御", {"empress_cap_pct": 50.0, "empress_extra_pct": 20.0}],
	]
	for row in defaults:
		_card_data[row[0]] = {"name": row[1], "desc_template": row[2], "hint_template": row[2], "params": row[3]}

# ─────────────────────────────────────────────
# 配表工具方法
# ─────────────────────────────────────────────
func _get_all_params(card_id: int) -> Dictionary:
	var result: Dictionary = _extra_params.duplicate()
	var cd: Dictionary = _card_data.get(card_id, {})
	var params: Dictionary = cd.get("params", {})
	for k: String in params.keys():
		result[k] = params[k]
	return result

func _resolve_template(tmpl: String, params: Dictionary) -> String:
	var result: String = tmpl
	for k: String in params.keys():
		var v: float = float(params[k])
		var vstr: String = str(int(v)) if v == int(v) else "%.1f" % v
		result = result.replace("{" + k + "}", vstr)
	return result

func get_card_name(card: TarotCard) -> String:
	var cd: Dictionary = _card_data.get(int(card), {})
	return cd.get("name", "未知") if not cd.is_empty() else "未知"

func get_card_desc(card: TarotCard) -> String:
	var cid: int = int(card)
	var cd: Dictionary = _card_data.get(cid, {})
	if cd.is_empty(): return ""
	return _resolve_template(cd.get("desc_template", ""), _get_all_params(cid))

func get_param(key: String, card_id: int = -1) -> float:
	if card_id >= 0:
		var params: Dictionary = _get_all_params(card_id)
		if params.has(key): return float(params[key])
	return float(_extra_params.get(key, 0.0))

# ─────────────────────────────────────────────
# 触发与获取
# ─────────────────────────────────────────────
func check_level_trigger(new_level: int) -> Array[TarotCard]:
	if new_level not in TRIGGER_LEVELS: return []
	if new_level in state.triggered_levels: return []
	state.triggered_levels.append(new_level)
	return _draw_three()

func _draw_three() -> Array[TarotCard]:
	var pool: Array[TarotCard] = []
	for c in TarotCard.values():
		if c not in owned_cards: pool.append(c as TarotCard)
	pool.shuffle()
	var count: int = mini(3, pool.size())
	var result: Array[TarotCard] = []
	for i in count: result.append(pool[i])
	return result

## 抽取指定数量的塔罗牌（用于命定之人天赋）
func draw_cards(count: int) -> Array[TarotCard]:
	var pool: Array[TarotCard] = []
	for c in TarotCard.values():
		if c not in owned_cards: pool.append(c as TarotCard)
	pool.shuffle()
	var draw_count: int = mini(count, pool.size())
	var result: Array[TarotCard] = []
	for i in draw_count: result.append(pool[i])
	return result

func pick_card(card: TarotCard, equipment_system: EquipmentSystem) -> Array[TarotCard]:
	var gained: Array[TarotCard] = []
	_apply_card(card)
	gained.append(card)

	if card == TarotCard.THE_STAR:
		var star_count: int = int(get_param("star_count", int(TarotCard.THE_STAR)))
		if star_count <= 0: star_count = 2
		var extra_pool: Array[TarotCard] = []
		for c in TarotCard.values():
			if c not in owned_cards and c not in gained and c != TarotCard.THE_STAR:
				extra_pool.append(c as TarotCard)
		extra_pool.shuffle()
		var extra_count: int = mini(star_count, extra_pool.size())
		for i in extra_count:
			_apply_card(extra_pool[i])
			gained.append(extra_pool[i])

	return gained

func _apply_card(card: TarotCard) -> void:
	if card in owned_cards: return
	owned_cards.append(card)

	var cid: int = int(card)
	match card:
		TarotCard.THE_WORLD:
			var wa: float = get_param("world_atk", cid)
			var wh: float = get_param("world_hp", cid)
			bonus_crit_rate_pct += get_param("world_cr", cid)
			bonus_crit_dmg_pct += get_param("world_cd", cid)
			bonus_attack += wa
			bonus_hp += wh
			_world_bonus_attack = wa
			_world_bonus_hp = wh
		TarotCard.THE_SUN:
			state.sun_revive_available = true
		TarotCard.THE_CHARIOT:
			bonus_life_steal_pct += get_param("chariot_steal", cid)
		TarotCard.THE_EMPEROR:
			state.emperor_revive_available = true

# ─────────────────────────────────────────────
# 事件回调
# ─────────────────────────────────────────────
func on_kill(weapon_level: int, armor_level: int) -> void:
	if TarotCard.DEATH in owned_cards:
		var mult: float = get_param("death_per_kill", int(TarotCard.DEATH))
		if mult <= 0.0: mult = 1.0
		var gain: float = float(weapon_level) * mult
		bonus_attack += gain
		state.death_bonus_attack += gain

	if TarotCard.THE_HANGED in owned_cards:
		var gain: float = float(armor_level) * get_param("hanged_hp_mult", int(TarotCard.THE_HANGED))
		bonus_hp += gain
		state.hanged_bonus_hp += gain

	if TarotCard.JUDGEMENT in owned_cards:
		var gain: float = float(armor_level) * get_param("judge_per_kill", int(TarotCard.JUDGEMENT))
		bonus_crit_dmg_pct += gain
		state.judgement_bonus_crit_dmg += gain

	state.kill_count += 1

func on_enhance_fail() -> void:
	if TarotCard.WHEEL not in owned_cards: return
	var cid: int = int(TarotCard.WHEEL)
	var ga: float = get_param("wheel_atk", cid)
	var gh: float = get_param("wheel_hp", cid)
	var gc: float = get_param("wheel_cd", cid)
	var gi: float = get_param("wheel_ignore", cid)
	bonus_attack += ga
	bonus_hp += gh
	bonus_crit_dmg_pct += gc
	bonus_ignore_def += gi
	state.wheel_bonus_attack += ga
	state.wheel_bonus_hp += gh
	state.wheel_bonus_crit_dmg += gc
	state.wheel_bonus_ignore_def += gi
	state.wheel_fail_count += 1
	state.consecutive_fails += 1

func on_enhance_success() -> void:
	state.consecutive_fails = 0

func on_hp_lost(amount: float) -> void:
	if TarotCard.JUSTICE not in owned_cards: return
	state.justice_hp_debt += amount
	var per_hp: float = get_param("justice_per_hp", int(TarotCard.JUSTICE))
	if per_hp <= 0.0: per_hp = 100.0
	var stacks: int = int(state.justice_hp_debt / per_hp)
	if stacks > 0:
		bonus_attack += float(stacks)
		state.justice_total_bonus += float(stacks)
		state.justice_hp_lost_accumulated += float(stacks) * per_hp
		state.justice_hp_debt = fmod(state.justice_hp_debt, per_hp)

func on_attack_pope(monster_attack: float) -> Dictionary:
	if TarotCard.THE_HIEROPHANT not in owned_cards:
		return {"stolen": 0.0, "is_pity": false, "msg": ""}

	var cid: int = int(TarotCard.THE_HIEROPHANT)
	var pope_rate: float = get_param("pope_rate", cid) / 100.0
	var steal_pct: float = get_param("pope_steal_pct", cid) / 100.0
	var pity_max: int = int(get_param("pope_pity", cid))
	if pity_max <= 0: pity_max = 14

	pope_pity_triggered = false
	var triggered: bool = false

	if state.hierophant_pity_counter >= pity_max:
		triggered = true
		pope_pity_triggered = true
	elif randf() < pope_rate:
		triggered = true

	if triggered:
		state.hierophant_pity_counter = 0
		var stolen: float = monster_attack * steal_pct
		bonus_attack += stolen
		state.hierophant_total_stolen += stolen
		var msg: String = "[color=#FFD700][教皇%s] 窃取+%.2f攻[/color]" % ["·保底" if pope_pity_triggered else "", stolen]
		return {"stolen": stolen, "is_pity": pope_pity_triggered, "msg": msg}
	else:
		state.hierophant_pity_counter += 1
		return {"stolen": 0.0, "is_pity": false, "msg": ""}

func on_attack_emperor(monster_defense: float) -> Dictionary:
	if TarotCard.THE_EMPEROR not in owned_cards:
		return {"stolen_def": 0.0, "msg": ""}
	var cid: int = int(TarotCard.THE_EMPEROR)
	var steal_pct: float = get_param("emperor_steal_pct", cid) / 100.0
	var steal_def_pct: float = get_param("emperor_steal_def", cid) / 100.0
	if randf() < steal_pct:
		var stolen: float = monster_defense * steal_def_pct
		bonus_ignore_def += stolen
		state.emperor_total_def_stolen += stolen
		var msg: String = "[color=#BF9000][皇帝] 掠夺+%.1f无视防御[/color]" % stolen
		return {"stolen_def": stolen, "msg": msg}
	return {"stolen_def": 0.0, "msg": ""}

# ─────────────────────────────────────────────
# 实时加成计算
# ─────────────────────────────────────────────
func get_chariot_attack(max_hp: float, current_hp: float) -> float:
	if TarotCard.THE_CHARIOT not in owned_cards: return 0.0
	var lost_pct: float = get_param("chariot_lost_pct", int(TarotCard.THE_CHARIOT)) / 100.0
	return maxf(max_hp - current_hp, 0.0) * lost_pct

func get_moon_attack(total_defense: float) -> float:
	if TarotCard.THE_MOON not in owned_cards: return 0.0
	var def_pct: float = get_param("moon_def_pct", int(TarotCard.THE_MOON)) / 100.0
	return total_defense * def_pct

func get_strength_attack(crit_dmg_total: float) -> float:
	if TarotCard.STRENGTH not in owned_cards: return 0.0
	return crit_dmg_total * get_param("strength_cd_mult", int(TarotCard.STRENGTH))

func get_devil_attack(accessory_level: int) -> float:
	if TarotCard.THE_DEVIL not in owned_cards: return 0.0
	return float(accessory_level) * get_param("devil_atk_per_lv", int(TarotCard.THE_DEVIL))

func get_devil_life_steal_pct(accessory_level: int) -> float:
	if TarotCard.THE_DEVIL not in owned_cards: return 0.0
	return float(accessory_level) * get_param("devil_ls_per_lv", int(TarotCard.THE_DEVIL))

func get_fool_attack(current_gold: int) -> float:
	if TarotCard.THE_FOOL not in owned_cards: return 0.0
	return float(current_gold) * get_param("fool_gold_pct", int(TarotCard.THE_FOOL)) / 100.0

func has_devil() -> bool:
	return TarotCard.THE_DEVIL in owned_cards

func get_high_priestess_charges() -> int:
	if TarotCard.THE_HIGH_PRIESTESS not in owned_cards: return 0
	return int(get_param("high_priestess_charges", int(TarotCard.THE_HIGH_PRIESTESS)))

func get_emperor_charges() -> int:
	if TarotCard.THE_EMPEROR not in owned_cards: return 0
	return int(get_param("emperor_charges", int(TarotCard.THE_EMPEROR)))

func check_emperor_revive() -> bool:
	if TarotCard.THE_EMPEROR not in owned_cards: return false
	var cid: int = int(TarotCard.THE_EMPEROR)
	return randf() < get_param("emperor_revive_pct", cid) / 100.0

## 旧的API，保留兼容
func on_inspect_magician(player_attack: float, player_crit_dmg_mult: float) -> Dictionary:
	if TarotCard.THE_MAGICIAN not in owned_cards: return {"damage": 0.0, "msg": ""}
	var cid: int = int(TarotCard.THE_MAGICIAN)
	var dmg_pct: float = get_param("magician_dmg_pct", cid) / 100.0
	var damage: float = player_attack * dmg_pct * player_crit_dmg_mult
	return {"damage": damage, "msg": "[color=#FF4444][魔术师·洞察] 暴击 %.0f 伤害[/color]" % damage}

## 新的API：使用统一伤害计算公式计算魔术师伤害
func calc_magician_damage(
	player_stats: CharacterStats,
	monster: MonsterData,
	equipment_list: Array[EquipmentData],
	formula_config: Dictionary
) -> DamageFormula.DamageResult:
	if TarotCard.THE_MAGICIAN not in owned_cards:
		var empty_result := DamageFormula.DamageResult.new()
		return empty_result
	
	var cid: int = int(TarotCard.THE_MAGICIAN)
	var dmg_pct: float = get_param("magician_dmg_pct", cid) / 100.0
	
	## 使用DamageFormula的统一接口计算伤害
	## 魔术师效果：造成攻击力 × dmg_pct 的伤害，必定暴击
	var result := DamageFormula.player_attack_with_custom_atk(
		player_stats.get_total_attack() * dmg_pct,  ## 自定义攻击力（原攻击 × 魔术师百分比）
		player_stats,
		monster,
		equipment_list,
		formula_config,
		1.0,  ## 暴击率上限100%
		2.0   ## 溢出转化率
	)
	
	## 强制设置为暴击（魔术师效果）
	result.is_crit = true
	
	return result

func get_magician_degrade_mult() -> float:
	if TarotCard.THE_MAGICIAN not in owned_cards: return 1.0
	return maxf(get_param("magician_degrade_mult", int(TarotCard.THE_MAGICIAN)), 1.0)

func get_magician_tier(accessory_level: int) -> int:
	if TarotCard.THE_MAGICIAN not in owned_cards: return 0
	var cid: int = int(TarotCard.THE_MAGICIAN)
	var equip1: int = int(get_param("magician_equip1", cid))
	var equip2: int = int(get_param("magician_equip2", cid))
	if accessory_level >= equip2: return 2
	elif accessory_level >= equip1: return 1
	return 0

func on_inspect_empress(monster_defense: float, player_defense: float) -> Dictionary:
	if TarotCard.THE_EMPRESS not in owned_cards: return {"stolen_def": 0.0, "msg": ""}
	var cid: int = int(TarotCard.THE_EMPRESS)
	var cap_pct: float = get_param("empress_cap_pct", cid) / 100.0
	var steal_amount: float = monster_defense * 0.01
	var cap: float = player_defense * cap_pct
	steal_amount = minf(steal_amount, cap)
	if steal_amount < 0.01: return {"stolen_def": 0.0, "msg": ""}
	bonus_ignore_def += steal_amount
	state.empress_total_def_stolen += steal_amount
	return {"stolen_def": steal_amount, "msg": "[color=#FF88AA][皇后·洞察] 掠夺+%.1f无视防御[/color]" % steal_amount}

func get_empress_extra_pct() -> float:
	if TarotCard.THE_EMPRESS not in owned_cards: return 0.0
	return get_param("empress_extra_pct", int(TarotCard.THE_EMPRESS)) / 100.0

func get_gold_multiplier() -> float:
	if TarotCard.THE_LOVERS in owned_cards:
		var mult: float = get_param("gold_pct_mult", int(TarotCard.THE_LOVERS))
		if mult > 0.0: return mult
		var pct: float = get_param("gold_pct", int(TarotCard.THE_LOVERS))
		return 1.0 + pct / 100.0
	return 1.0

# ─────────────────────────────────────────────
# 汇总方法
# ─────────────────────────────────────────────
func get_total_bonus_attack() -> float: return bonus_attack
func get_total_bonus_hp() -> float: return bonus_hp
func get_total_bonus_crit_dmg_pct() -> float: return bonus_crit_dmg_pct
func get_total_bonus_crit_rate_pct() -> float: return bonus_crit_rate_pct
func get_total_bonus_life_steal_pct() -> float: return bonus_life_steal_pct
func get_total_bonus_ignore_def() -> float: return bonus_ignore_def

# ─────────────────────────────────────────────
# UI方法
# ─────────────────────────────────────────────
func get_owned_summary() -> String:
	if owned_cards.is_empty(): return "无"
	var names: Array[String] = []
	for c in owned_cards: names.append(get_card_name(c))
	return "  ".join(names)

func get_owned_detail_bbcode(ctx: Dictionary) -> String:
	if owned_cards.is_empty(): return "[color=#666666]暂无塔罗牌[/color]"
	var lines: Array[String] = []
	for c in owned_cards:
		lines.append("[color=#CC99FF]✦ %s[/color] [color=#DDDDDD]%s[/color]" % [get_card_name(c), _get_effect_summary(c, ctx)])
	if TarotCard.THE_HIEROPHANT in owned_cards:
		var pity: int = int(get_param("pope_pity", int(TarotCard.THE_HIEROPHANT)))
		var remain: int = pity - state.hierophant_pity_counter
		if remain <= 0:
			lines.append("[color=#FFD700]  ↑ 教皇：[保底就绪！][/color]")
		else:
			lines.append("[color=#AAAAAA]  ↑ 教皇保底：还差 %d 次[/color]" % remain)
	return "\n".join(lines)

func _get_effect_summary(card: TarotCard, ctx: Dictionary) -> String:
	var cid: int = int(card)
	match card:
		TarotCard.THE_LOVERS: return "金币×%.1f" % get_gold_multiplier()
		TarotCard.THE_CHARIOT:
			var ls: float = get_param("chariot_steal", cid)
			var atk: float = get_chariot_attack(ctx.get("max_hp", 0.0), ctx.get("current_hp", 0.0))
			return "吸血+%.0f%% 损失HP→+%.1f攻" % [ls, atk]
		TarotCard.DEATH: return "击杀积累攻击+%.1f" % state.death_bonus_attack
		TarotCard.THE_HANGED: return "击杀积累生命+%.0f" % state.hanged_bonus_hp
		TarotCard.JUDGEMENT: return "击杀积累爆伤+%.1f%%" % state.judgement_bonus_crit_dmg
		TarotCard.WHEEL:
			return "失败积累: +%.0f攻 +%.0f血 +%.1f%%爆伤 +%.0f无视防" % [
				state.wheel_bonus_attack, state.wheel_bonus_hp,
				state.wheel_bonus_crit_dmg, state.wheel_bonus_ignore_def]
		TarotCard.THE_HIEROPHANT:
			var rate: float = get_param("pope_rate", cid)
			var steal_pct: float = get_param("pope_steal_pct", cid)
			return "%.0f%%概率窃取%.0f%%攻 已积累+%.1f攻" % [rate, steal_pct, state.hierophant_total_stolen]
		TarotCard.THE_MOON: return "防御→+%.1f攻" % get_moon_attack(ctx.get("total_defense", 0.0))
		TarotCard.THE_SUN: return "满血复活（%s）" % ("可用" if state.sun_revive_available else "已用")
		TarotCard.THE_STAR: return "已额外获得塔罗牌"
		TarotCard.STRENGTH: return "爆伤→+%.1f攻" % get_strength_attack(ctx.get("total_crit_dmg", 0.0))
		TarotCard.JUSTICE:
			var per: float = get_param("justice_per_hp", cid)
			return "每损失%.0fHP+1攻 已积累+%.0f攻 (欠%.0fHP)" % [per, state.justice_total_bonus, state.justice_hp_debt]
		TarotCard.THE_WORLD:
			return "+%.0f%%暴击 +%.0f%%爆伤 +%.0f攻 +%.0f血" % [
				get_param("world_cr", cid), get_param("world_cd", cid), _world_bonus_attack, _world_bonus_hp]
		TarotCard.THE_DEVIL:
			var acc_lv: int = int(ctx.get("accessory_level", 0))
			return "暴击率=0 饰品Lv%d→+%.0f攻 +%.0f%%吸血" % [acc_lv, get_devil_attack(acc_lv), get_devil_life_steal_pct(acc_lv)]
		TarotCard.THE_FOOL: return "金币→+%.1f攻" % get_fool_attack(int(ctx.get("current_gold", 0)))
		TarotCard.THE_HIGH_PRIESTESS: return "%d次回城机会" % get_high_priestess_charges()
		TarotCard.THE_EMPEROR:
			var revive_pct: float = get_param("emperor_revive_pct", cid)
			var steal_pct: float = get_param("emperor_steal_pct", cid)
			return "%d次回城 | %.0f%%复活 | %.0f%%掠夺防(已+%.1f)" % [
				get_emperor_charges(), revive_pct, steal_pct, state.emperor_total_def_stolen]
		TarotCard.THE_MAGICIAN:
			var dmg_pct: float = get_param("magician_dmg_pct", cid)
			var degrade_mult: float = get_param("magician_degrade_mult", cid)
			var equip_lv: int = int(ctx.get("accessory_level", 0))
			var tier: String = "基础"
			if equip_lv >= int(get_param("magician_equip2", cid)): tier = "满级"
			elif equip_lv >= int(get_param("magician_equip1", cid)): tier = "进阶"
			return "洞察造成%.0f%%暴击伤害 退化×%.0f（%s）" % [dmg_pct, degrade_mult, tier]
		TarotCard.THE_EMPRESS:
			var cap_pct: float = get_param("empress_cap_pct", cid)
			var extra_pct: float = get_param("empress_extra_pct", cid)
			return "洞察掠夺1%%防御(上限%.0f%%) %.0f%%额外退化(已+%.1f)" % [cap_pct, extra_pct, state.empress_total_def_stolen]
	return ""
