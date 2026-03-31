## 装备数据资源
## 固定装备，通过金币升级，所有属性从配表按等级查表
class_name EquipmentData
extends Resource

enum Rarity { COMMON, UNCOMMON, RARE, EPIC, LEGENDARY, MYTHIC }
enum EquipType { WEAPON, ARMOR, ACCESSORY }

@export var equip_type: EquipType = EquipType.WEAPON
@export var enhance_level: int = 0    ## 当前强化等级（0~max_level）
@export var max_enhance_level: int = 100

## 从配表缓存的当前等级属性（由外部DataManager填入）
var _cached_name: String = ""
var _cached_attack: float = 0.0
var _cached_crit_rate: float = 0.0   ## 武器暴击率，单位 %（存储为%，使用时/100）
var _cached_life_steal: float = 0.0  ## 武器吸血率，单位 %
var _cached_hp: float = 0.0
var _cached_defense: float = 0.0
var _cached_crit_dmg: float = 0.0    ## 饰品爆伤加成，单位 %
var _cached_ignore_def: float = 0.0  ## 无视防御，单位 点（直接减对方防御数值）

## 由 EquipmentSystem 每次更新等级后调用
func refresh_from_data(dm: DataManager) -> void:
	match equip_type:
		EquipType.WEAPON:
			var d: Dictionary = dm.get_weapon_at_level(enhance_level)
			if d.is_empty():
				push_error("[EquipmentData] 武器等级 %d 无配表数据" % enhance_level)
				return
			_cached_name       = str(d["name"])
			_cached_attack     = float(d["attack"])
			_cached_crit_rate  = float(d["crit_rate"])
			_cached_life_steal = float(d["life_steal"])
			max_enhance_level  = dm.get_equipment_max_level()
		EquipType.ARMOR:
			var d: Dictionary = dm.get_armor_at_level(enhance_level)
			if d.is_empty():
				push_error("[EquipmentData] 护甲等级 %d 无配表数据" % enhance_level)
				return
			_cached_name    = str(d["name"])
			_cached_hp      = float(d["hp"])
			_cached_defense = float(d["defense"])
			max_enhance_level = dm.get_equipment_max_level()
		EquipType.ACCESSORY:
			var d: Dictionary = dm.get_accessory_at_level(enhance_level)
			if d.is_empty():
				push_error("[EquipmentData] 饰品等级 %d 无配表数据" % enhance_level)
				return
			_cached_name       = str(d["name"])
			_cached_crit_dmg   = float(d["crit_dmg"])
			_cached_ignore_def = float(d["ignore_def"])
			max_enhance_level  = dm.get_equipment_max_level()

## 属性访问
func get_attack_bonus() -> float:
	return _cached_attack

func get_hp_bonus() -> float:
	return _cached_hp

func get_defense_bonus() -> float:
	return _cached_defense

func get_crit_rate_bonus() -> float:
	return _cached_crit_rate / 100.0  ## 转为小数

func get_life_steal_pct() -> float:
	return _cached_life_steal / 100.0  ## 转为小数（5级=0.01即1%）

func get_crit_damage_bonus() -> float:
	return _cached_crit_dmg / 100.0   ## 转为小数

func get_ignore_def_points() -> float:
	return _cached_ignore_def  ## 单位：点，直接减对方防御数值

## 稀有度（根据强化等级）
func get_current_rarity() -> Rarity:
	if enhance_level >= 99:    return Rarity.MYTHIC
	elif enhance_level >= 85:  return Rarity.LEGENDARY
	elif enhance_level >= 70:  return Rarity.EPIC
	elif enhance_level >= 55:  return Rarity.RARE
	elif enhance_level >= 40:  return Rarity.UNCOMMON
	return Rarity.COMMON

func get_rarity_color() -> String:
	match get_current_rarity():
		Rarity.MYTHIC:    return "#FF4500"
		Rarity.LEGENDARY: return "#FF8000"
		Rarity.EPIC:      return "#A335EE"
		Rarity.RARE:      return "#0070DD"
		Rarity.UNCOMMON:  return "#1EFF00"
		Rarity.COMMON:    return "#AAAAAA"
		_: return "#FFFFFF"

func get_rarity_name() -> String:
	match get_current_rarity():
		Rarity.MYTHIC:    return "神器"
		Rarity.LEGENDARY: return "传说"
		Rarity.EPIC:      return "史诗"
		Rarity.RARE:      return "稀有"
		Rarity.UNCOMMON:  return "优秀"
		Rarity.COMMON:    return "普通"
		_: return "未知"

func get_type_name() -> String:
	match equip_type:
		EquipType.WEAPON:    return "武器"
		EquipType.ARMOR:     return "护甲"
		EquipType.ACCESSORY: return "饰品"
		_: return "未知"

func get_current_name() -> String:
	return _cached_name

func get_summary() -> String:
	var color: String = get_rarity_color()
	var name_str: String = "[color=%s][%s]%s +%d[/color]" % [color, get_rarity_name(), _cached_name, enhance_level]
	var attrs: String = ""
	match equip_type:
		EquipType.WEAPON:
			attrs = "  攻击[color=#FF8C00]+%.0f[/color]  暴击[color=#FFFF00]+%.1f%%[/color]" % [_cached_attack, _cached_crit_rate]
			if _cached_life_steal > 0:
				attrs += "  吸血[color=#FF88FF]+%.0f%%[/color]" % _cached_life_steal
		EquipType.ARMOR:
			attrs = "  生命[color=#00FF88]+%.0f[/color]  防御[color=#88AAFF]+%.0f[/color]" % [_cached_hp, _cached_defense]
		EquipType.ACCESSORY:
			attrs = "  爆伤[color=#FF6666]+%.1f%%[/color]" % _cached_crit_dmg
			if _cached_ignore_def > 0:
				attrs += "  无视防御[color=#A335EE]-%.0f[/color]" % _cached_ignore_def
	return name_str + attrs
