## 天赋系统 - 管理12个天赋的获取、效果计算和状态管理
## 开局随机roll 3个天赋（白/蓝/金品质），玩家可选择确定或重roll
## 模仿TarotSystem的设计

class_name TalentSystem
extends Node

## 品质枚举
enum Quality { WHITE = 0, BLUE = 1, GOLD = 2 }

## 天赋ID枚举
enum TalentId {
	GODS_FAVOR = 1,      ## 诸神宠爱
	SCHOLAR_FAMILY = 2,  ## 书香世家
	TIME_TRAVELER = 3,   ## 穿越者
	KING_ARRIVAL = 4,    ## 君临天下
	FATED_ONE = 5,       ## 命定之人
	UNDEFINED = 6,       ## 无法定义
	NO_RETREAT = 7,      ## 死战不退
	INDECISIVE = 8,      ## 举棋不定
	MAGICAL_GIRL = 9,    ## 魔法少女
	DEPRESSION = 10,     ## 玉玉症
	SWORD_HEART = 11,    ## 剑心通明
	BROKEN_WILL = 12,    ## 身残志坚
}

## 品质概率（白:蓝:金 = 60:30:10）
const QUALITY_WEIGHTS: Array[float] = [60.0, 30.0, 10.0]

## 配表数据
var _talent_data: Dictionary = {}

## 运行时状态（集中管理）
var state: TalentState = TalentState.new()

## DataManager引用
var _data_manager: DataManager

## ==================== 初始化 ====================

func init(dm: DataManager) -> void:
	_data_manager = dm
	_load_talent_config()

func _load_talent_config() -> void:
	var cfg: Dictionary = _data_manager.get_talent_config()
	_talent_data.clear()
	
	var talents: Array = cfg.get("talents", [])
	for t: Dictionary in talents:
		var tid: int = int(t.get("id", 0))
		if tid <= 0: continue
		_talent_data[tid] = {
			"name": str(t.get("name", "未知")),
			"desc_template": str(t.get("desc_template", "")),
			"max_quality": int(t.get("max_quality", 0)),
			"params": t.get("params", {}),
		}

## ==================== 开局Roll天赋 ====================

## 随机roll 3个天赋，每个有品质
func roll_talents() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var available_ids: Array[int] = []
	
	for i in range(1, 13):  ## 1-12
		available_ids.append(i)
	
	available_ids.shuffle()
	
	for i in range(3):
		if available_ids.is_empty(): break
		var tid: int = available_ids.pop_front()
		var quality: int = _roll_quality(tid)
		result.append({
			"id": tid,
			"name": get_talent_name(tid),
			"quality": quality,
			"quality_name": _get_quality_name(quality),
			"desc": get_talent_desc(tid, quality),
		})
	
	return result

## 根据权重随机品质
func _roll_quality(talent_id: int) -> int:
	var data: Dictionary = _talent_data.get(talent_id, {})
	var max_q: int = data.get("max_quality", 2)
	
	## 如果天赋最高只有白品质，直接返回白
	if max_q <= 0:
		return Quality.WHITE
	
	## 根据权重抽取
	var total: float = 0.0
	for i in range(max_q + 1):
		total += QUALITY_WEIGHTS[i]
	
	var roll: float = randf() * total
	var cumulative: float = 0.0
	
	for i in range(max_q + 1):
		cumulative += QUALITY_WEIGHTS[i]
		if roll <= cumulative:
			return i
	
	return Quality.WHITE

func _get_quality_name(quality: int) -> String:
	match quality:
		Quality.WHITE: return "白"
		Quality.BLUE: return "蓝"
		Quality.GOLD: return "金"
	return "白"

## 确认选择天赋（三选二：从三个中选择最多两个）
## selected_indices: 玩家选择的索引数组（如[0, 2]表示选择第1和第3个）
func confirm_talents(rolled_talents: Array[Dictionary], selected_indices: Array[int]) -> void:
	state.reset()
	for idx in selected_indices:
		if idx >= 0 and idx < rolled_talents.size():
			var t: Dictionary = rolled_talents[idx]
			state.add_talent(t["id"], t["quality"])

## 获取最大可选择数量
func get_max_select_count() -> int:
	return 2

## ==================== 查询方法 ====================

func get_talent_name(talent_id: int) -> String:
	var data: Dictionary = _talent_data.get(talent_id, {})
	return data.get("name", "未知")

func get_talent_desc(talent_id: int, quality: int) -> String:
	var data: Dictionary = _talent_data.get(talent_id, {})
	var template: String = data.get("desc_template", "")
	var params: Dictionary = data.get("params", {})
	
	## 替换参数
	var result: String = template
	var param_idx: int = 1
	for key: String in params.keys():
		var values: Dictionary = params[key]
		var val: float = 0.0
		match quality:
			Quality.WHITE: val = values.get("white", 0.0)
			Quality.BLUE: val = values.get("blue", 0.0)
			Quality.GOLD: val = values.get("gold", 0.0)
		
		var val_str: String = str(int(val)) if val == int(val) else "%.1f" % val
		result = result.replace("{val%d}" % param_idx, val_str)
		param_idx += 1
	
	return result

func has_talent(talent_id: int) -> bool:
	return state.has_talent(talent_id)

func get_talent_quality(talent_id: int) -> int:
	return state.get_talent_quality(talent_id)

## ==================== 属性计算（与塔罗牌同乘区加算） ====================

## 乘区A：基础攻击加成（与塔罗牌bonus_attack同乘区）
func get_bonus_attack(base_attack: float, weapon_level: int) -> float:
	var bonus: float = 0.0
	
	## 死战不退：攻击力提升百分比
	if has_talent(TalentId.NO_RETREAT):
		var q: int = get_talent_quality(TalentId.NO_RETREAT)
		var pct: float = 0.0
		match q:
			Quality.WHITE: pct = 0.10
			Quality.BLUE: pct = 0.20
			Quality.GOLD: pct = 0.30
		bonus += base_attack * pct
	
	## 身残志坚：武器等级每级+X%攻击
	if has_talent(TalentId.BROKEN_WILL):
		var q: int = get_talent_quality(TalentId.BROKEN_WILL)
		var pct_per_lv: float = 0.0
		match q:
			Quality.WHITE: pct_per_lv = 0.01
			Quality.BLUE: pct_per_lv = 0.015
			Quality.GOLD: pct_per_lv = 0.02
		bonus += base_attack * (weapon_level * pct_per_lv)
	
	## 剑心通明：暴击积累攻击
	bonus += state.get_sword_heart_atk_bonus()
	
	## 魔法少女：洞察积累攻击
	bonus += state.get_magic_girl_atk_bonus()
	
	return bonus

## 乘区B：基础防御加成
func get_bonus_defense(base_defense: float, armor_level: int) -> float:
	var bonus: float = 0.0
	
	## 玉玉症：损失生命转化防御
	bonus += state.get_yuyu_def_bonus()
	
	## 魔法少女：洞察积累防御
	bonus += state.get_magic_girl_def_bonus()
	
	## 身残志坚：护甲等级每级+X%防御
	if has_talent(TalentId.BROKEN_WILL):
		var q: int = get_talent_quality(TalentId.BROKEN_WILL)
		var pct_per_lv: float = 0.0
		match q:
			Quality.WHITE: pct_per_lv = 0.01
			Quality.BLUE: pct_per_lv = 0.015
			Quality.GOLD: pct_per_lv = 0.02
		bonus += base_defense * (armor_level * pct_per_lv)
	
	return bonus

## 乘区C：基础生命加成
func get_bonus_hp() -> float:
	return state.get_magic_girl_hp_bonus()

## 乘区D：暴击率加成
func get_bonus_crit_rate() -> float:
	if has_talent(TalentId.SWORD_HEART):
		var q: int = get_talent_quality(TalentId.SWORD_HEART)
		match q:
			Quality.WHITE: return 0.12
			Quality.BLUE: return 0.15
			Quality.GOLD: return 0.18
	return 0.0

## 乘区E：暴击伤害加成
func get_bonus_crit_dmg() -> float:
	if has_talent(TalentId.SWORD_HEART):
		var q: int = get_talent_quality(TalentId.SWORD_HEART)
		match q:
			Quality.WHITE: return 0.12
			Quality.BLUE: return 0.15
			Quality.GOLD: return 0.18
	return 0.0

## 乘区F：金币获取倍率
func get_gold_multiplier() -> float:
	var mult: float = 1.0
	
	## 诸神宠爱
	if has_talent(TalentId.GODS_FAVOR):
		var q: int = get_talent_quality(TalentId.GODS_FAVOR)
		match q:
			Quality.WHITE: mult += 0.10
			Quality.BLUE: mult += 0.20
			Quality.GOLD: mult += 0.30
	
	return mult

## 乘区G：升级费用倍率（<1表示减少）
func get_level_cost_multiplier() -> float:
	if has_talent(TalentId.SCHOLAR_FAMILY):
		var q: int = get_talent_quality(TalentId.SCHOLAR_FAMILY)
		match q:
			Quality.WHITE: return 0.80  ## 减少20%
			Quality.BLUE: return 0.70   ## 减少30%
			Quality.GOLD: return 0.60   ## 减少40%
	return 1.0

## 金币减少倍率（剑心通明负面效果）
func get_gold_reduce_multiplier() -> float:
	if has_talent(TalentId.SWORD_HEART):
		var q: int = get_talent_quality(TalentId.SWORD_HEART)
		match q:
			Quality.WHITE: return 0.90  ## 减少10%
			Quality.BLUE: return 0.85   ## 减少15%
			Quality.GOLD: return 0.80   ## 减少20%
	return 1.0

## 身残志坚：攻防减少百分比（负面效果）
func get_stat_reduce_pct() -> float:
	if has_talent(TalentId.BROKEN_WILL):
		var q: int = get_talent_quality(TalentId.BROKEN_WILL)
		match q:
			Quality.WHITE: return 0.20
			Quality.BLUE: return 0.30
			Quality.GOLD: return 0.40
	return 0.0

## ==================== 特殊效果查询 ====================

## 穿越者：回城次数
func get_back_charges() -> int:
	if has_talent(TalentId.TIME_TRAVELER):
		var q: int = get_talent_quality(TalentId.TIME_TRAVELER)
		match q:
			Quality.WHITE: return 1
			Quality.BLUE: return 2
			Quality.GOLD: return 3
	return 0

## 命定之人：开局塔罗牌数量
func get_starting_tarot_count() -> int:
	if has_talent(TalentId.FATED_ONE):
		var q: int = get_talent_quality(TalentId.FATED_ONE)
		match q:
			Quality.WHITE: return 1
			Quality.BLUE: return 2
			Quality.GOLD: return 3
	return 0

## 无法定义：攻击退化标签概率
func get_degrade_chance() -> float:
	if has_talent(TalentId.UNDEFINED):
		var q: int = get_talent_quality(TalentId.UNDEFINED)
		match q:
			Quality.WHITE: return 0.10
			Quality.BLUE: return 0.20
			Quality.GOLD: return 0.30
	return 0.0

## 举棋不定：额外伤害百分比
func get_extra_damage_pct() -> float:
	if has_talent(TalentId.INDECISIVE):
		var q: int = get_talent_quality(TalentId.INDECISIVE)
		match q:
			Quality.WHITE: return 0.30
			Quality.BLUE: return 0.40
			Quality.GOLD: return 0.50
	return 0.0

## 是否隐藏防御按钮（死战不退）
func should_hide_defend() -> bool:
	return has_talent(TalentId.NO_RETREAT)

## 是否隐藏洞察按钮（死战不退）
func should_hide_inspect() -> bool:
	return has_talent(TalentId.NO_RETREAT)

## 是否隐藏武器升级（魔法少女）
func should_hide_weapon_upgrade() -> bool:
	return has_talent(TalentId.MAGICAL_GIRL)

## 是否随机决策（举棋不定）
func should_randomize_action() -> bool:
	if has_talent(TalentId.INDECISIVE):
		return randf() < 0.5
	return false

## 获取随机后的决策（举棋不定）
func get_randomized_action(original_action: int) -> int:
	if not has_talent(TalentId.INDECISIVE):
		return original_action
	
	## 50%概率变成另一种决策
	if randf() < 0.5:
		## 攻击<->防御<->洞察 循环
		var actions: Array[int] = [0, 1, 2]  ## ATTACK, DEFEND, INSPECT
		var current_idx: int = actions.find(original_action)
		if current_idx >= 0:
			## 随机选择另外两个之一
			var other: Array[int] = []
			for i in range(3):
				if i != current_idx:
					other.append(actions[i])
			return other[randi() % 2]
	
	return original_action

## ==================== 事件回调 ====================

## 魔法少女：洞察时触发
func on_inspect_magical_girl() -> Dictionary:
	if not has_talent(TalentId.MAGICAL_GIRL):
		return {"msg": ""}
	var q: int = get_talent_quality(TalentId.MAGICAL_GIRL)
	return state.on_inspect_magic_girl(q)

## 剑心通明：暴击时触发
func on_crit_sword_heart() -> Dictionary:
	if not has_talent(TalentId.SWORD_HEART):
		return {"msg": ""}
	return state.on_crit_sword_heart()

## 玉玉症：决策时触发
func on_action_yuyu(current_hp: float, max_hp: float) -> Dictionary:
	if not has_talent(TalentId.DEPRESSION):
		return {"msg": ""}
	var q: int = get_talent_quality(TalentId.DEPRESSION)
	return state.on_action_yuyu(current_hp, max_hp, q)

## 无法定义：攻击时触发退化标签
func on_attack_undefined() -> Dictionary:
	if not has_talent(TalentId.UNDEFINED):
		return {"triggered": false, "msg": ""}
	
	var chance: float = get_degrade_chance()
	if randf() < chance:
		return {
			"triggered": true,
			"msg": "[color=#FF6666][无法定义] 标签退化触发！[/color]"
		}
	
	return {"triggered": false, "msg": ""}

## 君临天下：进入新地图时触发
func on_enter_new_map_king_arrival() -> bool:
	return has_talent(TalentId.KING_ARRIVAL)

## ==================== UI方法 ====================

func get_selected_summary() -> String:
	if state.selected_talents.is_empty():
		return "[color=#666666]暂无天赋[/color]"
	
	var lines: Array[String] = []
	for t in state.selected_talents:
		var tid: int = t.get("id", 0)
		var q: int = t.get("quality", 0)
		var color: String = "#FFFFFF"
		match q:
			Quality.WHITE: color = "#CCCCCC"
			Quality.BLUE: color = "#4488FF"
			Quality.GOLD: color = "#FFD700"
		lines.append("[color=%s]【%s】%s[/color]" % [color, _get_quality_name(q), get_talent_name(tid)])
	
	return "  ".join(lines)

func get_selected_detail_bbcode() -> String:
	if state.selected_talents.is_empty():
		return "[color=#666666]暂无天赋[/color]"
	
	var lines: Array[String] = []
	for t in state.selected_talents:
		var tid: int = t.get("id", 0)
		var q: int = t.get("quality", 0)
		var color: String = "#FFFFFF"
		match q:
			Quality.WHITE: color = "#CCCCCC"
			Quality.BLUE: color = "#4488FF"
			Quality.GOLD: color = "#FFD700"
		lines.append("[color=%s]【%s】%s[/color] - %s" % [color, _get_quality_name(q), get_talent_name(tid), get_talent_desc(tid, q)])
	
	return "\n".join(lines)
