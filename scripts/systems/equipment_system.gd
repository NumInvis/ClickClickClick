## 装备管理系统
## 固定3件装备，金币强化，等级上限100，数值全从配表
class_name EquipmentSystem
extends Node

signal equipment_upgraded(slot: EquipmentData.EquipType, new_level: int, success: bool)

var equipped_items: Dictionary = {
	EquipmentData.EquipType.WEAPON:    null,
	EquipmentData.EquipType.ARMOR:     null,
	EquipmentData.EquipType.ACCESSORY: null,
}

var _dm: DataManager = null
## 连续失败计数（每失败一次+1%，成功时重置）
var _consecutive_fails: Dictionary = {
	EquipmentData.EquipType.WEAPON:    0,
	EquipmentData.EquipType.ARMOR:     0,
	EquipmentData.EquipType.ACCESSORY: 0,
}

func init(dm: DataManager) -> void:
	_dm = dm
	## 创建初始装备
	var weapon := EquipmentData.new()
	weapon.equip_type = EquipmentData.EquipType.WEAPON
	weapon.enhance_level = 0
	weapon.refresh_from_data(_dm)
	equipped_items[EquipmentData.EquipType.WEAPON] = weapon

	var armor := EquipmentData.new()
	armor.equip_type = EquipmentData.EquipType.ARMOR
	armor.enhance_level = 0
	armor.refresh_from_data(_dm)
	equipped_items[EquipmentData.EquipType.ARMOR] = armor

	var accessory := EquipmentData.new()
	accessory.equip_type = EquipmentData.EquipType.ACCESSORY
	accessory.enhance_level = 0
	accessory.refresh_from_data(_dm)
	equipped_items[EquipmentData.EquipType.ACCESSORY] = accessory

## 获取当前强化费用（完全从配表，不使用任何默认值）
func get_enhance_cost(slot: EquipmentData.EquipType) -> int:
	var equip: EquipmentData = equipped_items.get(slot)
	if equip == null: return 0
	var data: Dictionary
	match slot:
		EquipmentData.EquipType.WEAPON:    data = _dm.get_weapon_at_level(equip.enhance_level)
		EquipmentData.EquipType.ARMOR:     data = _dm.get_armor_at_level(equip.enhance_level)
		EquipmentData.EquipType.ACCESSORY: data = _dm.get_accessory_at_level(equip.enhance_level)
	return int(data.get("cost", 0))

## 获取当前成功率：基础成功率从配表读取，累积失败+1%，clamp 到 [1, 100]
func get_enhance_success_rate(slot: EquipmentData.EquipType) -> float:
	var equip: EquipmentData = equipped_items.get(slot)
	if equip == null: return 0.0
	var data: Dictionary
	match slot:
		EquipmentData.EquipType.WEAPON:    data = _dm.get_weapon_at_level(equip.enhance_level)
		EquipmentData.EquipType.ARMOR:     data = _dm.get_armor_at_level(equip.enhance_level)
		EquipmentData.EquipType.ACCESSORY: data = _dm.get_accessory_at_level(equip.enhance_level)
	var base_rate: float = float(data.get("success_rate", 0.0))
	var bonus: float = float(_consecutive_fails.get(slot, 0))
	return clampf(base_rate + bonus, 1.0, 100.0)

## 尝试强化（金币已在外部扣除）
## 返回 true=成功, false=失败
func enhance_equipment(slot: EquipmentData.EquipType) -> bool:
	var equip: EquipmentData = equipped_items.get(slot)
	if equip == null: return false
	if equip.enhance_level >= equip.max_enhance_level: return false

	var success_rate: float = get_enhance_success_rate(slot)
	var success: bool = randf() < (success_rate / 100.0)

	if success:
		equip.enhance_level += 1
		equip.refresh_from_data(_dm)
		_consecutive_fails[slot] = 0  ## 成功重置
	else:
		_consecutive_fails[slot] = _consecutive_fails.get(slot, 0) + 1  ## 失败累积

	equipment_upgraded.emit(slot, equip.enhance_level, success)
	return success

## 强制升级（用于天赋：君临天下）
func force_level_up(slot: EquipmentData.EquipType) -> bool:
	var equip: EquipmentData = equipped_items.get(slot)
	if equip == null: return false
	if equip.enhance_level >= equip.max_enhance_level: return false
	
	equip.enhance_level += 1
	equip.refresh_from_data(_dm)
	_consecutive_fails[slot] = 0
	equipment_upgraded.emit(slot, equip.enhance_level, true)
	return true

## 属性汇总
func get_total_attack_bonus() -> float:
	return _sum(func(e: EquipmentData) -> float: return e.get_attack_bonus())

func get_total_hp_bonus() -> float:
	return _sum(func(e: EquipmentData) -> float: return e.get_hp_bonus())

func get_total_defense_bonus() -> float:
	return _sum(func(e: EquipmentData) -> float: return e.get_defense_bonus())

func get_total_crit_rate_bonus() -> float:
	return _sum(func(e: EquipmentData) -> float: return e.get_crit_rate_bonus())

func get_total_life_steal_pct() -> float:
	return _sum(func(e: EquipmentData) -> float: return e.get_life_steal_pct())

func get_total_crit_damage_bonus() -> float:
	return _sum(func(e: EquipmentData) -> float: return e.get_crit_damage_bonus())

func get_total_ignore_def_points() -> float:
	return _sum(func(e: EquipmentData) -> float: return e.get_ignore_def_points())

func get_all_equipped() -> Array[EquipmentData]:
	var result: Array[EquipmentData] = []
	for key: Variant in equipped_items:
		var item: EquipmentData = equipped_items[key] as EquipmentData
		if item != null: result.append(item)
	return result

func _sum(fn: Callable) -> float:
	var total: float = 0.0
	for equip: EquipmentData in get_all_equipped():
		total += float(fn.call(equip))
	return total
