## 战斗结果类
## 职责：标准化战斗回合的结果结构
class_name BattleResult
extends RefCounted

## 事件类型枚举
enum EventType {
	NONE,
	PLAYER_ATTACK,          ## 玩家攻击
	MONSTER_COUNTER,        ## 怪物反击
	DEFEND_CONVERT,         ## 防御：攻击转防御
	DEFEND_BOOST,           ## 防御：防御加成
	TAROT_TAOTIE_HEAL,      ## 塔罗：饕餮回血
	TAROT_POPE_STEAL,       ## 塔罗：教皇偷取
	TAROT_EMPEROR_STEAL,    ## 塔罗：皇帝掠夺
	TAG_DEGRADE,            ## 标签：退化
	TAG_BEISHUI,            ## 标签：背水
	TAG_LINGYA,             ## 标签：灵压
	TAG_KUANGBAO,           ## 标签：狂暴
	TAG_FENLIE_REVIVE,      ## 标签：分裂复活
}

## 战斗事件类
class BattleEvent:
	var type: EventType = EventType.NONE
	var source: String = ""          ## 事件来源（玩家/怪物/塔罗/标签）
	var target: String = ""          ## 事件目标
	var value: float = 0.0           ## 数值（伤害/治疗/加成等）
	var description: String = ""     ## 描述文本
	var metadata: Dictionary = {}    ## 额外数据
	
	func _init(p_type: EventType, p_source: String, p_target: String, p_value: float, p_desc: String = "", p_meta: Dictionary = {}) -> void:
		type = p_type
		source = p_source
		target = p_target
		value = p_value
		description = p_desc
		metadata = p_meta

## 回合信息
var round: int = 0
var action: int = 0  ## BattleSimulator.Action

## 战斗后状态
var player_hp: float = 0.0
var monster_hp: float = 0.0
var player_hp_max: float = 0.0
var monster_hp_max: float = 0.0

## 事件列表
var events: Array[BattleEvent] = []

## 胜负结果
var winner: String = ""  ## 空=未分胜负，"勇者"/怪物名称

## 统计信息
var total_damage_dealt: float = 0.0      ## 玩家造成的总伤害
var total_damage_taken: float = 0.0      ## 玩家受到的总伤害
var total_healing: float = 0.0           ## 总治疗量

# ─────────────────────────────────────────────
# 构建方法
# ─────────────────────────────────────────────

## 添加事件
func add_event(type: EventType, source: String, target: String, value: float, description: String = "", metadata: Dictionary = {}) -> void:
	events.append(BattleEvent.new(type, source, target, value, description, metadata))
	
	## 更新统计
	match type:
		EventType.PLAYER_ATTACK:
			if value > 0:
				total_damage_dealt += value
		EventType.MONSTER_COUNTER:
			if value > 0:
				total_damage_taken += value
		EventType.TAROT_TAOTIE_HEAL:
			if value > 0:
				total_healing += value

## 转换为字典（用于旧代码兼容）
func to_dict() -> Dictionary:
	var event_dicts: Array = []
	for event in events:
		event_dicts.append({
			"type": _event_type_to_string(event.type),
			"source": event.source,
			"target": event.target,
			"value": event.value,
			"description": event.description,
			"metadata": event.metadata,
		})
	
	return {
		"round": round,
		"action": action,
		"player_hp": player_hp,
		"monster_hp": monster_hp,
		"player_hp_max": player_hp_max,
		"monster_hp_max": monster_hp_max,
		"events": event_dicts,
		"winner": winner,
		"total_damage_dealt": total_damage_dealt,
		"total_damage_taken": total_damage_taken,
		"total_healing": total_healing,
	}

## 从旧格式字典转换（兼容性）
static func from_legacy_dict(dict: Dictionary) -> BattleResult:
	var result := BattleResult.new()
	result.round = dict.get("round", 0)
	result.action = dict.get("action", 0)
	result.player_hp = dict.get("player_hp", 0.0)
	result.monster_hp = dict.get("monster_hp", 0.0)
	result.winner = dict.get("winner", "")
	
	## 转换旧格式的results数组
	var old_results: Array = dict.get("results", [])
	for r in old_results:
		var type_str: String = r.get("type", "")
		var event_type := _string_to_event_type(type_str)
		if event_type != EventType.NONE:
			result.add_event(
				event_type,
				r.get("source", ""),
				r.get("target", ""),
				r.get("value", 0.0),
				r.get("description", ""),
				r.get("metadata", {})
			)
	
	return result

# ─────────────────────────────────────────────
# 辅助方法
# ─────────────────────────────────────────────

static func _event_type_to_string(type: EventType) -> String:
	match type:
		EventType.PLAYER_ATTACK: return "player_attack"
		EventType.MONSTER_COUNTER: return "counter"
		EventType.DEFEND_CONVERT: return "defend_convert"
		EventType.DEFEND_BOOST: return "defend"
		EventType.TAROT_TAOTIE_HEAL: return "taotie_heal"
		EventType.TAROT_POPE_STEAL: return "pope_steal"
		EventType.TAROT_EMPEROR_STEAL: return "emperor_steal"
		EventType.TAG_DEGRADE: return "inspect_degrade"
		EventType.TAG_BEISHUI: return "beishui"
		EventType.TAG_LINGYA: return "lingya"
		EventType.TAG_KUANGBAO: return "kuangbao"
		EventType.TAG_FENLIE_REVIVE: return "fenlie_revive"
		_: return ""

static func _string_to_event_type(type_str: String) -> EventType:
	match type_str:
		"player_attack": return EventType.PLAYER_ATTACK
		"counter": return EventType.MONSTER_COUNTER
		"defend_convert": return EventType.DEFEND_CONVERT
		"defend": return EventType.DEFEND_BOOST
		"taotie_heal": return EventType.TAROT_TAOTIE_HEAL
		"pope_steal": return EventType.TAROT_POPE_STEAL
		"emperor_steal": return EventType.TAROT_EMPEROR_STEAL
		"inspect_degrade": return EventType.TAG_DEGRADE
		"beishui": return EventType.TAG_BEISHUI
		"lingya": return EventType.TAG_LINGYA
		"kuangbao": return EventType.TAG_KUANGBAO
		"fenlie_revive": return EventType.TAG_FENLIE_REVIVE
		_: return EventType.NONE

## 获取特定类型的事件
func get_events_by_type(type: EventType) -> Array[BattleEvent]:
	var filtered: Array[BattleEvent] = []
	for event in events:
		if event.type == type:
			filtered.append(event)
	return filtered

## 获取玩家攻击事件
func get_player_attack_event() -> BattleEvent:
	for event in events:
		if event.type == EventType.PLAYER_ATTACK:
			return event
	return null

## 获取怪物反击事件
func get_monster_counter_event() -> BattleEvent:
	for event in events:
		if event.type == EventType.MONSTER_COUNTER:
			return event
	return null

## 是否有分裂复活
func has_fenlie_revive() -> bool:
	for event in events:
		if event.type == EventType.TAG_FENLIE_REVIVE:
			return true
	return false

## 获取防御转化数值
func get_defend_convert_amount() -> float:
	for event in events:
		if event.type == EventType.DEFEND_CONVERT:
			return event.value
	return 0.0
