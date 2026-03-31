## 核心伤害计算公式
## 防御乘区 = (守方等级 + 守方防御) / (100 + 攻方等级 + 守方防御)
## 无视防御 = 直接减少对方防御数值（减到0为止）
## 防御最多减到0，不会变负数
## 暴击率溢出 → 转化为额外爆伤
## ⚠️ 表格为唯一真相来源，不使用任何硬编码默认值
class_name DamageFormula
extends RefCounted

class DamageResult:
	var final_damage: float = 0.0
	var is_crit: bool = false
	var raw_attack: float = 1.0
	var crit_multiplier: float = 1.0
	var defense_factor: float = 0.0  ## 被减免的比例
	var effective_defense: float = 0.0
	var life_steal_heal: float = 0.0  ## 吸血回复量

## 玩家攻击怪物
static func player_attack(
	player_stats: CharacterStats,
	monster: MonsterData,
	equipment_list: Array[EquipmentData],
	formula_config: Dictionary,
	crit_rate_cap: float = 1.0,
	overflow_crit_to_crit_dmg_ratio: float = 1.0
) -> DamageResult:
	var result := DamageResult.new()

	## ── 攻击区 ──
	var total_attack: float = player_stats.get_total_attack()
	for equip: EquipmentData in equipment_list:
		if equip: total_attack += equip.get_attack_bonus()
	result.raw_attack = total_attack

	## ── 暴击区（溢出转爆伤）──
	var raw_crit_rate: float = player_stats.get_crit_rate()
	var total_crit_dmg: float = player_stats.get_crit_damage()
	var total_life_steal: float = player_stats.tarot_bonus_life_steal
	for equip: EquipmentData in equipment_list:
		if equip:
			raw_crit_rate += equip.get_crit_rate_bonus()
			total_crit_dmg += equip.get_crit_damage_bonus()
			total_life_steal += equip.get_life_steal_pct()

	## 溢出的暴击率 → 按比例转化为额外爆伤
	if raw_crit_rate > crit_rate_cap:
		var overflow: float = raw_crit_rate - crit_rate_cap
		total_crit_dmg += overflow * overflow_crit_to_crit_dmg_ratio
		raw_crit_rate = crit_rate_cap

	var is_crit: bool = randf() < raw_crit_rate
	result.is_crit = is_crit
	result.crit_multiplier = total_crit_dmg if is_crit else 1.0

	## ── 无视防御：减少对方防御力数值（减到0为止）──
	var ignore_def_pts: float = 0.0
	for equip: EquipmentData in equipment_list:
		if equip: ignore_def_pts += equip.get_ignore_def_points()
	var eff_def: float = maxf(monster.defense - ignore_def_pts, 0.0)
	result.effective_defense = eff_def

	## ── 防御区：(守方等级 + 守方防御) / (100 + 攻方等级 + 守方防御) ──
	var def_cap: float = float(formula_config["防御减免上限"])
	var reduction: float = (float(monster.level) + eff_def) / (100.0 + float(player_stats.level) + eff_def)
	reduction = clampf(reduction, 0.0, def_cap)
	result.defense_factor = reduction

	## 最终伤害
	var min_dmg: float = float(formula_config["最低伤害"])
	result.final_damage = maxf(total_attack * result.crit_multiplier * (1.0 - reduction), min_dmg)

	## ── 吸血：基于最终伤害的吸血百分比 ──
	result.life_steal_heal = result.final_damage * total_life_steal

	return result

## 玩家使用自定义攻击力攻击怪物（用于防御决策）
static func player_attack_with_custom_atk(
	custom_atk: float,
	player_stats: CharacterStats,
	monster: MonsterData,
	equipment_list: Array[EquipmentData],
	formula_config: Dictionary,
	crit_rate_cap: float = 1.0,
	overflow_crit_to_crit_dmg_ratio: float = 1.0
) -> DamageResult:
	var result := DamageResult.new()

	## ── 攻击区 ──
	result.raw_attack = custom_atk

	## ── 暴击区（溢出转爆伤）──
	var raw_crit_rate: float = player_stats.get_crit_rate()
	var total_crit_dmg: float = player_stats.get_crit_damage()
	var total_life_steal: float = player_stats.tarot_bonus_life_steal
	for equip: EquipmentData in equipment_list:
		if equip:
			raw_crit_rate += equip.get_crit_rate_bonus()
			total_crit_dmg += equip.get_crit_damage_bonus()
			total_life_steal += equip.get_life_steal_pct()

	## 溢出的暴击率 → 按比例转化为额外爆伤
	if raw_crit_rate > crit_rate_cap:
		var overflow: float = raw_crit_rate - crit_rate_cap
		total_crit_dmg += overflow * overflow_crit_to_crit_dmg_ratio
		raw_crit_rate = crit_rate_cap

	var is_crit: bool = randf() < raw_crit_rate
	result.is_crit = is_crit
	result.crit_multiplier = total_crit_dmg if is_crit else 1.0

	## ── 无视防御：减少对方防御力数值（减到0为止）──
	var ignore_def_pts: float = 0.0
	for equip: EquipmentData in equipment_list:
		if equip: ignore_def_pts += equip.get_ignore_def_points()
	var eff_def: float = maxf(monster.defense - ignore_def_pts, 0.0)
	result.effective_defense = eff_def

	## ── 防御区：(守方等级 + 守方防御) / (100 + 攻方等级 + 守方防御) ──
	var def_cap: float = float(formula_config["防御减免上限"])
	var reduction: float = (float(monster.level) + eff_def) / (100.0 + float(player_stats.level) + eff_def)
	reduction = clampf(reduction, 0.0, def_cap)
	result.defense_factor = reduction

	## 最终伤害
	var min_dmg: float = float(formula_config["最低伤害"])
	result.final_damage = maxf(custom_atk * result.crit_multiplier * (1.0 - reduction), min_dmg)

	## ── 吸血 ──
	result.life_steal_heal = result.final_damage * total_life_steal

	return result

## 怪物攻击玩家（无暴击）
## 防御区：(守方等级 + 守方防御) / (100 + 攻方等级 + 守方防御)
## 玩家有效防御 = max(玩家防御 - 怪物无视防御, 0)
## 怪物无视防御 = INT(0.1 * 怪物防御力)
static func monster_attack(
	monster: MonsterData,
	player_defense: float,
	player_level: int,
	formula_config: Dictionary
) -> DamageResult:
	var result := DamageResult.new()
	result.is_crit = false
	result.crit_multiplier = 1.0
	result.raw_attack = monster.attack

	var def_cap: float = float(formula_config["防御减免上限"])
	## 怪物无视防御 = INT(0.1 * 防御力)，玩家防御最多减到0
	var monster_ignore_def: float = float(monster.get_ignore_def())
	var eff_player_def: float = maxf(player_defense - monster_ignore_def, 0.0)
	## 防御区：(守方等级 + 守方防御) / (100 + 攻方等级 + 守方防御)
	var reduction: float = (float(player_level) + eff_player_def) / (100.0 + float(monster.level) + eff_player_def)
	## 减免上限99%，下限0%
	reduction = clampf(reduction, 0.0, def_cap)
	result.defense_factor = reduction
	result.effective_defense = eff_player_def

	var min_dmg: float = float(formula_config["最低伤害"])
	result.final_damage = maxf(monster.attack * (1.0 - reduction), min_dmg)
	result.life_steal_heal = 0.0
	return result
