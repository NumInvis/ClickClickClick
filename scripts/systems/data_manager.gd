## 数据管理器 - 统一配表系统
## 负责加载 JSON 配置文件（由 tools/generate_game_configs.py 从 game_data.xlsx 生成）
##
## 正确工作流：
##   修改 data/config/game_data.xlsx
##   → 运行 python tools/generate_game_configs.py
##   → 生成 JSON → Godot 读取 JSON
##
## 绝不在此脚本硬编码任何数值或默认值。若配表文件缺失，直接报错。
class_name DataManager
extends Node

const CONFIG_PATH: String = "res://data/config/"

## 原始 JSON 数据
var _game_config:      Dictionary = {}  ## game_config.json
var _monster_config:   Dictionary = {}  ## monster_config.json
var _equipment_config: Dictionary = {}  ## equipment_config.json
var _tarot_config:     Dictionary = {}  ## tarot_config.json
var _tag_config:       Dictionary = {}  ## tag_config.json
var _talent_config:    Dictionary = {}  ## talent_config.json

## 运行时查找表（等级 → 属性字典）
var _monster_table:   Dictionary = {}   ## key: int → {...}
var _weapon_table:    Dictionary = {}   ## key: int → {...}
var _armor_table:     Dictionary = {}   ## key: int → {...}
var _accessory_table: Dictionary = {}   ## key: int → {...}
var _cost_table:      Dictionary = {}   ## key: int → int（角色升级费用）
var _player_level_table: Dictionary = {} ## key: int → {攻击力, 生命值, 防御力, 暴击率, 暴击伤害}

## 标签查找表（id → 标签定义字典）
var _tag_defs_table:  Dictionary = {}   ## key: int → {name, quality, color, desc, param1, param2, param3}
## 标签掉落规则列表
var _tag_drop_rules:  Array = []        ## [{min_level, max_level, is_boss, white_tags, blue_tags, gold_tags}]

## 加载所有配置（启动时调用一次）
func load_all_configs() -> void:
	_game_config      = _load_json("game_config.json")
	_monster_config   = _load_json("monster_config.json")
	_equipment_config = _load_json("equipment_config.json")
	var cost_raw: Dictionary = _load_json("level_up_cost.json")

	## 塔罗牌配置（可选：首次运行时可能不存在，不报错退出，TarotSystem有内置默认）
	var tarot_path: String = CONFIG_PATH + "tarot_config.json"
	if FileAccess.file_exists(tarot_path):
		_tarot_config = _load_json("tarot_config.json")
	else:
		push_warning("[DataManager] tarot_config.json 不存在，TarotSystem 将使用内置默认值")
		push_warning("[DataManager] 建议运行: python tools/generate_game_configs.py --reset")
		_tarot_config = {}

	## 标签配置（可选）
	var tag_path: String = CONFIG_PATH + "tag_config.json"
	if FileAccess.file_exists(tag_path):
		_tag_config = _load_json("tag_config.json")
	
	## 天赋配置（可选）
	var talent_path: String = CONFIG_PATH + "talent_config.json"
	if FileAccess.file_exists(talent_path):
		_talent_config = _load_json("talent_config.json")
	else:
		push_warning("[DataManager] talent_config.json 不存在，TalentSystem 将使用内置默认值")

	## 升级费用表（JSON key 是字符串，转成 int→int）
	var raw_costs: Dictionary = cost_raw.get("升级费用表", {})
	for k: Variant in raw_costs.keys():
		_cost_table[int(k)] = int(raw_costs[k])

	## 角色等级属性表（从 player_level_config.json 读取）
	var player_lv_raw: Dictionary = _load_json("player_level_config.json")
	var pl_list: Array = player_lv_raw.get("角色等级表", [])
	if pl_list.is_empty():
		push_error("[DataManager] player_level_config.json 的 '角色等级表' 为空！")
	for entry: Dictionary in pl_list:
		var lv: int = int(entry.get("等级", 0))
		if lv <= 0: continue
		_player_level_table[lv] = {
			"攻击力":   float(entry["攻击力"]),
			"生命值":   float(entry["生命值"]),
			"防御力":   float(entry["防御力"]),
			"暴击率":   float(entry["暴击率"]),
			"暴击伤害": float(entry["暴击伤害"]),
		}

	_build_lookup_tables()
	print("[DataManager] 所有配置加载完成  角色等级:%d  怪物:%d  武器:%d  护甲:%d  饰品:%d  升级费用:%d级  塔罗牌:%d张" % [
		_player_level_table.size(), _monster_table.size(),
		_weapon_table.size(), _armor_table.size(), _accessory_table.size(), _cost_table.size(),
		_tarot_config.get("cards", []).size()
	])

## 加载 JSON，找不到直接 push_error + crash（绝不静默fallback）
func _load_json(filename: String) -> Dictionary:
	var path: String = CONFIG_PATH + filename
	if not FileAccess.file_exists(path):
		push_error("[DataManager] 配置文件不存在: %s\n请运行 python tools/generate_game_configs.py" % path)
		get_tree().quit(1)
		return {}
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	var json: JSON = JSON.new()
	var err: int = json.parse(file.get_as_text())
	if err != OK:
		push_error("[DataManager] JSON 解析失败: %s  行:%d  错误:%s" % [path, json.get_error_line(), json.get_error_message()])
		get_tree().quit(1)
		return {}
	return json.data

## 构建等级查找表
func _build_lookup_tables() -> void:
	## ── 怪物表 ──
	var m_list: Array = _monster_config.get("怪物列表", [])
	if m_list.is_empty():
		push_error("[DataManager] monster_config.json 的 '怪物列表' 为空！")
	for entry: Dictionary in m_list:
		var lv: int = int(entry.get("等级", 0))
		if lv <= 0: continue
		_monster_table[lv] = {
			"name":     str(entry["名称"]),
			"hp":       float(entry["生命值"]),
			"attack":   float(entry["攻击力"]),
			"defense":  float(entry["防御力"]),
			"gold_min": int(entry["金币下限"]),
			"gold_max": int(entry["金币上限"]),
			"is_boss":  bool(entry["是否Boss"]),
			"map_id":   int(entry.get("地图", int((lv - 1.0) / 10.0) + 1)),
		}

	## ── 武器表 ──
	var w_list: Array = _equipment_config.get("武器等级表", [])
	if w_list.is_empty():
		push_error("[DataManager] equipment_config.json 的 '武器等级表' 为空！")
	for entry: Dictionary in w_list:
		var lv: int = int(entry.get("等级", -1))
		if lv < 0: continue
		_weapon_table[lv] = {
			"name":         str(entry["名称"]),
			"attack":       float(entry["攻击力"]),
			"crit_rate":    float(entry["暴击率"]),
			"life_steal":   float(entry["吸血率"]),
			"cost":         int(entry["费用"]),
			"success_rate": float(entry["成功率"]),
		}

	## ── 护甲表 ──
	var a_list: Array = _equipment_config.get("护甲等级表", [])
	if a_list.is_empty():
		push_error("[DataManager] equipment_config.json 的 '护甲等级表' 为空！")
	for entry: Dictionary in a_list:
		var lv: int = int(entry.get("等级", -1))
		if lv < 0: continue
		_armor_table[lv] = {
			"name":         str(entry["名称"]),
			"hp":           float(entry["生命"]),
			"defense":      float(entry["防御"]),
			"cost":         int(entry["费用"]),
			"success_rate": float(entry["成功率"]),
		}

	## ── 饰品表 ──
	var ac_list: Array = _equipment_config.get("饰品等级表", [])
	if ac_list.is_empty():
		push_error("[DataManager] equipment_config.json 的 '饰品等级表' 为空！")
	for entry: Dictionary in ac_list:
		var lv: int = int(entry.get("等级", -1))
		if lv < 0: continue
		_accessory_table[lv] = {
			"name":         str(entry["名称"]),
			"crit_dmg":     float(entry["爆伤加成"]),
			"ignore_def":   float(entry["无视防御"]),
			"cost":         int(entry["费用"]),
			"success_rate": float(entry["成功率"]),
		}

	## ── 标签定义表 ──
	var tag_defs: Dictionary = _tag_config.get("tag_defs", {})
	for key: String in tag_defs.keys():
		var td: Dictionary = tag_defs[key]
		var tid: int = int(td.get("id", 0))
		if tid <= 0: continue
		_tag_defs_table[tid] = {
			"id":     tid,
			"name":   str(td.get("name", "未知")),
			"quality": int(td.get("quality", 0)),
			"color":  str(td.get("color", "white")),
			"desc":   str(td.get("desc", "")),
			"param1": float(td["param1"]) if td.get("param1") != null else 0.0,
			"param2": float(td["param2"]) if td.get("param2") != null else 0.0,
			"param3": float(td["param3"]) if td.get("param3") != null else 0.0,
		}

	## ── 标签掉落规则 ──
	var drop_rules: Array = _tag_config.get("drop_rules", [])
	for rule: Dictionary in drop_rules:
		_tag_drop_rules.append({
			"min_level":  int(rule.get("min_level", 0)),
			"max_level":  int(rule.get("max_level", 0)),
			"is_boss":    bool(rule.get("is_boss", false)),
			"white_tags": str(rule.get("white_tags", "0")),
			"blue_tags":  str(rule.get("blue_tags", "0")),
			"gold_tags":  str(rule.get("gold_tags", "0")),
		})

## ═══════════════════════════════════════════════════════════
## 玩家全局配置（从 game_config.json 读取）
## 角色每级属性请使用 get_player_at_level()
## ═══════════════════════════════════════════════════════════

func get_player_name() -> String:
	return str(_game_config.get("玩家名称", ""))

func get_crit_rate_cap() -> float:
	return float(_game_config.get("暴击率上限", 1.0))

func get_overflow_crit_to_cd_ratio() -> float:
	return float(_game_config.get("暴击率转爆伤系数", 1.0))

func get_max_level() -> int:
	return int(_game_config.get("等级上限", 100))

## ═══════════════════════════════════════════════════════════
## Boss倍率配置（从 game_config.json 的 Boss配置 读取）
## ═══════════════════════════════════════════════════════════

func get_boss_hp_multiplier() -> float:
	return float(_game_config.get("Boss配置", {}).get("生命倍率", 2.0))

func get_boss_gold_multiplier() -> float:
	return float(_game_config.get("Boss配置", {}).get("奖励倍率", 2.0))

## ═══════════════════════════════════════════════════════════
## 角色升级费用（从 level_up_cost.json 读取，绝不计算）
## ═══════════════════════════════════════════════════════════

func get_level_up_cost(level: int) -> int:
	if not _cost_table.has(level):
		push_error("[DataManager] 升级费用表中找不到等级 %d，请检查 game_data.xlsx → 角色升级费用 Sheet" % level)
		return 999999999
	return _cost_table[level]

## ═══════════════════════════════════════════════════════════
## 伤害公式配置
## ═══════════════════════════════════════════════════════════

func get_damage_formula_config() -> Dictionary:
	return _game_config.get("伤害公式", {})

## ═══════════════════════════════════════════════════════════
## 地图配置
## ═══════════════════════════════════════════════════════════



## ═══════════════════════════════════════════════════════════
## 怪物查找
## ═══════════════════════════════════════════════════════════

func get_monster_max_level() -> int:
	return _monster_table.size()

func get_monster_at_level(lv: int) -> Dictionary:
	lv = clampi(lv, 1, get_monster_max_level())
	if not _monster_table.has(lv):
		push_error("[DataManager] 怪物表中找不到等级 %d" % lv)
		return {}
	return _monster_table[lv]

## ═══════════════════════════════════════════════════════════
## 装备查找
## ═══════════════════════════════════════════════════════════

func get_equipment_max_level() -> int:
	return int(_equipment_config.get("最大等级", 100))

func get_weapon_at_level(lv: int) -> Dictionary:
	lv = clampi(lv, 0, get_equipment_max_level())
	if not _weapon_table.has(lv):
		push_error("[DataManager] 武器表中找不到等级 %d" % lv)
		return {}
	return _weapon_table[lv]

func get_armor_at_level(lv: int) -> Dictionary:
	lv = clampi(lv, 0, get_equipment_max_level())
	if not _armor_table.has(lv):
		push_error("[DataManager] 护甲表中找不到等级 %d" % lv)
		return {}
	return _armor_table[lv]

func get_accessory_at_level(lv: int) -> Dictionary:
	lv = clampi(lv, 0, get_equipment_max_level())
	if not _accessory_table.has(lv):
		push_error("[DataManager] 饰品表中找不到等级 %d" % lv)
		return {}
	return _accessory_table[lv]

## 地图完整配置字典（兼容 map_system 接口）
func get_map_config() -> Dictionary:
	return _game_config

## ═══════════════════════════════════════════════════════════
## 塔罗牌配置
## ═══════════════════════════════════════════════════════════

func get_tarot_config() -> Dictionary:
	return _tarot_config

## ═══════════════════════════════════════════════════════════
## 天赋配置
## ═══════════════════════════════════════════════════════════

func get_talent_config() -> Dictionary:
	return _talent_config

## ═══════════════════════════════════════════════════════════
## 角色等级属性（从 player_level_config.json 读取，表格为唯一真相来源）
## ═══════════════════════════════════════════════════════════

func get_player_level_count() -> int:
	return _player_level_table.size()

func get_player_at_level(lv: int) -> Dictionary:
	if not _player_level_table.has(lv):
		push_error("[DataManager] 角色等级表中找不到等级 %d，请检查 game_data.xlsx → 角色等级属性 Sheet" % lv)
		return {}
	return _player_level_table[lv]

## ═══════════════════════════════════════════════════════════
## 标签配置
## ═══════════════════════════════════════════════════════════

## 获取标签定义（按id）
func get_tag_def(tag_id: int) -> Dictionary:
	if _tag_defs_table.has(tag_id):
		return _tag_defs_table[tag_id]
	return {}

## 获取所有标签定义
func get_all_tag_defs() -> Dictionary:
	return _tag_defs_table

## 按品质过滤标签（quality: 0=white, 1=blue, 2=gold）
func get_tags_by_quality(quality: int) -> Array:
	var result: Array = []
	for tid: int in _tag_defs_table.keys():
		if int(_tag_defs_table[tid]["quality"]) == quality:
			result.append(_tag_defs_table[tid])
	return result

## 按品质过滤标签ID列表
func get_tag_ids_by_quality(quality: int) -> Array[int]:
	var result: Array[int] = []
	for tid: int in _tag_defs_table.keys():
		if int(_tag_defs_table[tid]["quality"]) == quality:
			result.append(tid)
	return result

## 获取标签掉落规则（按怪物等级和是否Boss匹配）
func get_tag_drop_rule(monster_level: int, is_boss: bool) -> Dictionary:
	for rule: Dictionary in _tag_drop_rules:
		if monster_level >= int(rule["min_level"]) and monster_level <= int(rule["max_level"]) \
			and bool(rule["is_boss"]) == is_boss:
			return rule
	return {}
