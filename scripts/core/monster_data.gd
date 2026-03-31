## 怪物数据资源
## 通过等级直接查配表，不再用线性公式
class_name MonsterData
extends Resource

@export var display_name: String = ""
@export var level: int = 1
@export var hp: float = 0.0
@export var attack: float = 0.0
@export var defense: float = 0.0
@export var is_boss: bool = false
@export var gold_min: int = 0
@export var gold_max: int = 0

var current_hp: float = 0.0

## 无视防御 = INT(0.1 * 防御力)
func get_ignore_def() -> int:
	return int(defense * 0.1)

## 标签系统（运行时生成）
var tags: Array[TagSystem.TagInstance] = []

## 堕落标签：本回合是否禁用了玩家的某个决策
## -1 = 未禁用, 0=攻击, 1=防御, 2=洞察
var disabled_action: int = -1

func get_power() -> int:
	return int(attack * 10 + hp * 0.1 + defense * 5 + level * 100)

func take_damage(damage: float) -> void:
	current_hp = maxf(current_hp - damage, 0.0)

func reset_hp() -> void:
	current_hp = hp

func is_dead() -> bool:
	return current_hp <= 0.0

## 从DataManager查表创建怪物。Boss自动乘以倍率。
static func create(monster_level: int, dm: DataManager) -> MonsterData:
	var data := MonsterData.new()
	data.level = monster_level

	var entry: Dictionary = dm.get_monster_at_level(monster_level)
	if entry.is_empty():
		push_error("[MonsterData] 找不到等级 %d 的怪物配置，请检查 game_data.xlsx" % monster_level)
		return data

	data.display_name = str(entry["name"])
	data.attack       = float(entry["attack"])
	data.defense      = float(entry["defense"])
	data.gold_min     = int(entry["gold_min"])
	data.gold_max     = int(entry["gold_max"])
	data.is_boss      = bool(entry["is_boss"])

	## Boss HP和金币在运行时乘以倍率（倍率存于Boss配置Sheet）
	if data.is_boss:
		var hp_mult: float  = dm.get_boss_hp_multiplier()
		var gold_mult: float = dm.get_boss_gold_multiplier()
		data.hp       = float(entry["hp"]) * hp_mult
		data.gold_min = int(float(data.gold_min) * gold_mult)
		data.gold_max = int(float(data.gold_max) * gold_mult)
	else:
		data.hp = float(entry["hp"])

	data.current_hp   = data.hp

	return data
