## 天赋状态资源 - 集中管理天赋的累积状态和运行时数据
## 模仿TarotState的设计，支持序列化保存/加载
##
## 属性乘区设计（与塔罗牌同一乘区内加算）：
## 乘区A（基础攻击加成）: 死战不退攻击力提升%、身残志坚武器等级加成、剑心通明暴击积累攻击
## 乘区B（基础防御加成）: 玉玉症损失生命转化防御、魔法少女洞察积累防御
## 乘区C（基础生命加成）: 魔法少女洞察积累生命
## 乘区D（暴击率加成）: 剑心通明暴击率
## 乘区E（暴击伤害加成）: 剑心通明暴击伤害
## 乘区F（金币获取）: 诸神宠爱、玉玉症转化金币
## 乘区G（升级费用）: 书香世家减少费用
## 特殊效果（独立处理）: 穿越者回城、君临天下自动升级、命定之人开局塔罗、无法定义标签退化、
##                       死战不退隐藏UI、举棋不定随机决策、魔法少女隐藏武器升级

class_name TalentState
extends Resource

## 品质枚举
enum Quality { WHITE = 0, BLUE = 1, GOLD = 2 }

## 已选中的天赋列表 [{id: int, quality: int}]
@export var selected_talents: Array[Dictionary] = []

## 累积状态（需要在游戏中持久化的）
## 魔法少女：洞察积累属性
@export var magic_girl_atk_accumulated: float = 0.0
@export var magic_girl_def_accumulated: float = 0.0
@export var magic_girl_hp_accumulated: float = 0.0

## 剑心通明：暴击积累攻击
@export var sword_heart_atk_accumulated: float = 0.0

## 玉玉症：损失生命转化
@export var yuyu_hp_lost_accumulated: float = 0.0
@export var yuyu_def_accumulated: float = 0.0
@export var yuyu_gold_accumulated: float = 0.0

## 身残志坚：装备等级加成缓存（用于显示）
@export var disabled_weapon_upgrade: bool = false  ## 魔法少女禁用武器升级

## 重置所有状态
func reset() -> void:
	selected_talents.clear()
	magic_girl_atk_accumulated = 0.0
	magic_girl_def_accumulated = 0.0
	magic_girl_hp_accumulated = 0.0
	sword_heart_atk_accumulated = 0.0
	yuyu_hp_lost_accumulated = 0.0
	yuyu_def_accumulated = 0.0
	yuyu_gold_accumulated = 0.0
	disabled_weapon_upgrade = false

## 检查是否拥有某个天赋
func has_talent(talent_id: int) -> bool:
	for t in selected_talents:
		if t.get("id") == talent_id:
			return true
	return false

## 获取天赋品质（如果不存在返回-1）
func get_talent_quality(talent_id: int) -> int:
	for t in selected_talents:
		if t.get("id") == talent_id:
			return t.get("quality", 0)
	return -1

## 添加天赋
func add_talent(talent_id: int, quality: int) -> void:
	if has_talent(talent_id):
		return
	selected_talents.append({"id": talent_id, "quality": quality})
	# 特殊处理：魔法少女禁用武器升级
	if talent_id == 9:  ## 魔法少女
		disabled_weapon_upgrade = true

## 序列化：转换为字典（用于存档）
func to_dict() -> Dictionary:
	return {
		"selected_talents": selected_talents.duplicate(),
		"magic_girl_atk_accumulated": magic_girl_atk_accumulated,
		"magic_girl_def_accumulated": magic_girl_def_accumulated,
		"magic_girl_hp_accumulated": magic_girl_hp_accumulated,
		"sword_heart_atk_accumulated": sword_heart_atk_accumulated,
		"yuyu_hp_lost_accumulated": yuyu_hp_lost_accumulated,
		"yuyu_def_accumulated": yuyu_def_accumulated,
		"yuyu_gold_accumulated": yuyu_gold_accumulated,
		"disabled_weapon_upgrade": disabled_weapon_upgrade,
	}

## 反序列化：从字典加载（用于读档）
func from_dict(data: Dictionary) -> void:
	reset()
	selected_talents = data.get("selected_talents", [])
	magic_girl_atk_accumulated = data.get("magic_girl_atk_accumulated", 0.0)
	magic_girl_def_accumulated = data.get("magic_girl_def_accumulated", 0.0)
	magic_girl_hp_accumulated = data.get("magic_girl_hp_accumulated", 0.0)
	sword_heart_atk_accumulated = data.get("sword_heart_atk_accumulated", 0.0)
	yuyu_hp_lost_accumulated = data.get("yuyu_hp_lost_accumulated", 0.0)
	yuyu_def_accumulated = data.get("yuyu_def_accumulated", 0.0)
	yuyu_gold_accumulated = data.get("yuyu_gold_accumulated", 0.0)
	disabled_weapon_upgrade = data.get("disabled_weapon_upgrade", false)

## ==================== 事件回调 ====================

## 魔法少女：洞察时触发
func on_inspect_magic_girl(quality: int) -> Dictionary:
	var atk_gain: float = 0.0
	var def_gain: float = 0.0
	var hp_gain: float = 0.0
	
	match quality:
		Quality.WHITE:
			atk_gain = 2.0
			def_gain = 1.0
			hp_gain = 10.0
		Quality.BLUE:
			atk_gain = 3.0
			def_gain = 1.0
			hp_gain = 15.0
		Quality.GOLD:
			atk_gain = 4.0
			def_gain = 1.0
			hp_gain = 20.0
	
	magic_girl_atk_accumulated += atk_gain
	magic_girl_def_accumulated += def_gain
	magic_girl_hp_accumulated += hp_gain
	
	return {
		"atk_gain": atk_gain,
		"def_gain": def_gain,
		"hp_gain": hp_gain,
		"msg": "[color=#FF88CC][魔法少女] 洞察成长 +%.0f攻 +%.0f防 +%.0f血[/color]" % [atk_gain, def_gain, hp_gain]
	}

## 剑心通明：暴击时触发
func on_crit_sword_heart() -> Dictionary:
	sword_heart_atk_accumulated += 2.0
	return {
		"atk_gain": 2.0,
		"msg": "[color=#FF4444][剑心通明] 暴击领悟 +2攻[/color]"
	}

## 玉玉症：决策时触发
func on_action_yuyu(current_hp: float, max_hp: float, quality: int) -> Dictionary:
	var loss_pct: float = 0.0
	match quality:
		Quality.WHITE: loss_pct = 0.03
		Quality.BLUE: loss_pct = 0.04
		Quality.GOLD: loss_pct = 0.05
	
	var hp_loss: float = current_hp * loss_pct
	yuyu_hp_lost_accumulated += hp_loss
	
	## 每损失100生命提高1防御和1金币
	var stacks: int = int(yuyu_hp_lost_accumulated / 100.0)
	var def_gain: float = 0.0
	var gold_gain: float = 0.0
	
	if stacks > 0:
		def_gain = float(stacks)
		gold_gain = float(stacks)
		yuyu_def_accumulated += def_gain
		yuyu_gold_accumulated += gold_gain
		yuyu_hp_lost_accumulated -= stacks * 100.0
	
	return {
		"hp_loss": hp_loss,
		"def_gain": def_gain,
		"gold_gain": gold_gain,
		"msg": "[color=#9966CC][玉玉症] 损失%.0f血[/color]" % hp_loss if def_gain == 0 else "[color=#9966CC][玉玉症] 损失%.0f血 转化+%.0f防 +%.0f金币[/color]" % [hp_loss, def_gain, gold_gain]
	}

## ==================== 属性计算 ====================

## 获取魔法少女积累的攻击加成
func get_magic_girl_atk_bonus() -> float:
	return magic_girl_atk_accumulated

## 获取魔法少女积累的防御加成
func get_magic_girl_def_bonus() -> float:
	return magic_girl_def_accumulated

## 获取魔法少女积累的生命加成
func get_magic_girl_hp_bonus() -> float:
	return magic_girl_hp_accumulated

## 获取剑心通明积累的攻击加成
func get_sword_heart_atk_bonus() -> float:
	return sword_heart_atk_accumulated

## 获取玉玉症积累的防御加成
func get_yuyu_def_bonus() -> float:
	return yuyu_def_accumulated

## 获取玉玉症积累的金币加成
func get_yuyu_gold_bonus() -> float:
	return yuyu_gold_accumulated
