## 角色属性数据资源
## 所有属性值直接从配表逐级读取（data_manager.get_player_at_level(level)）
## 表格是唯一真相来源，此文件不包含任何硬编码数值或公式
class_name CharacterStats
extends Resource

@export var display_name: String = ""
@export var level: int = 1

## 角色等级上限（由 main.gd 从配表填入）
var max_level: int = 100

## 当前等级的属性（由 _refresh_from_table() 从配表查找表更新）
var base_attack: float = 0.0
var base_hp: float = 0.0
var base_defense: float = 0.0
var base_crit_rate: float = 0.0
var base_crit_damage: float = 1.5

## 旧的成长值字段保留（仅用于UI显示"成长"信息，不影响计算）
var attack_growth: float = 0.0
var hp_growth: float = 0.0
var defense_growth: float = 0.0
var crit_rate_growth: float = 0.0
var crit_damage_growth: float = 0.0

## 暴击率上限（由 main.gd 从配表填入）
var max_crit_rate: float = 1.0
## 暴击溢出转爆伤系数（由 main.gd 从配表填入，默认1.0=1:1）
var overflow_crit_to_crit_dmg: float = 1.0

## 塔罗牌额外加成（由 main.gd 在每次战斗前从 TarotSystem 计算后填入）
var tarot_bonus_attack: float = 0.0
var tarot_bonus_crit_rate: float = 0.0   ## 小数，如0.1=10%
var tarot_bonus_crit_dmg: float = 0.0    ## 小数，如0.2=20%
var tarot_bonus_life_steal: float = 0.0  ## 小数，如0.1=10%
var tarot_devil_no_crit: bool = false     ## 恶魔：强制暴击率=0

## 角色等级属性查找表引用（由 main.gd 设置）
var _player_level_table: Dictionary = {}

## 设置查找表引用
func set_level_table(table: Dictionary) -> void:
	_player_level_table = table

## 从查找表刷新当前等级的属性（每次等级变化后调用）
func refresh_from_table() -> void:
	if _player_level_table.is_empty():
		push_error("[CharacterStats] 角色等级属性查找表为空！")
		return
	if not _player_level_table.has(level):
		push_error("[CharacterStats] 查找表中没有等级 %d" % level)
		return
	var row: Dictionary = _player_level_table[level]
	base_attack = float(row.get("攻击力", 0.0))
	base_hp = float(row.get("生命值", 0.0))
	base_defense = float(row.get("防御力", 0.0))
	base_crit_rate = float(row.get("暴击率", 0.0))
	base_crit_damage = float(row.get("暴击伤害", 1.5))

	## 计算成长值（用于UI显示）
	if level >= 2 and _player_level_table.has(level - 1):
		var prev: Dictionary = _player_level_table[level - 1]
		attack_growth = base_attack - float(prev.get("攻击力", 0.0))
		hp_growth = base_hp - float(prev.get("生命值", 0.0))
		defense_growth = base_defense - float(prev.get("防御力", 0.0))
		crit_rate_growth = base_crit_rate - float(prev.get("暴击率", 0.0))
		crit_damage_growth = base_crit_damage - float(prev.get("暴击伤害", 1.5))

func get_total_attack() -> float:
	return base_attack + tarot_bonus_attack

func get_total_hp() -> float:
	return base_hp

func get_total_defense() -> float:
	return base_defense

## 角色本身暴击率（未加装备），不超过上限
func get_crit_rate() -> float:
	if tarot_devil_no_crit:
		return 0.0
	return minf(base_crit_rate + tarot_bonus_crit_rate, max_crit_rate)

func get_crit_damage() -> float:
	return base_crit_damage + tarot_bonus_crit_dmg

func get_power() -> int:
	return int(get_total_attack() * 10 + get_total_hp() + get_total_defense() * 5 + get_crit_rate() * 1000 + get_crit_damage() * 200)

func level_up() -> bool:
	if level >= max_level:
		return false
	level += 1
	refresh_from_table()
	return true
