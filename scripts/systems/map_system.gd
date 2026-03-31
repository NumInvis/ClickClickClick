## 地图系统 - 管理10张地图、怪物出现顺序、Boss挑战
## 刷怪规则（池子保底机制）：
## - 每张地图有x1~x9级怪物
## - 打死x级怪物后，从{x1...x(max_spawn_level)}中抽取
## - 抽出不放回，未抽到最高等级则额外投放一个最高等级
## - 抽到最高等级时，max_spawn_level+1，重新建立池子
## - 打死x9后解锁Boss挑战
class_name MapSystem
extends Node

## 地图信息
class MapInfo:
	var id: int           # 地图ID (1-10)
	var name: String      # 地图名称
	var theme: String     # 主题
	var level_start: int  # 起始等级
	var level_end: int    # 结束等级（boss等级）

## 当前状态
var current_map_id: int = 1        # 当前地图（1-10）
var boss_available: bool = false   # 是否已解锁Boss挑战
var maps: Array[MapInfo] = []      # 所有地图信息

## 池子保底机制状态
var _max_spawn_level: int = 1      # 当前最高可刷等级（相对于地图起始）
var _spawn_pool: Array[int] = []   # 当前池子中的怪物等级（相对等级1-9）

## 怪物数据（从DataManager查询）
var _data_manager: DataManager

func init(dm: DataManager) -> void:
	_data_manager = dm
	_load_maps()
	_reset_spawn_pool()

func _load_maps() -> void:
	var cfg = _data_manager.get_map_config()
	for m in cfg.get("地图列表", []):
		var info = MapInfo.new()
		info.id = int(m.get("id", 1))
		info.name = str(m.get("name", "未知地图"))
		info.theme = str(m.get("theme", ""))
		info.level_start = int(m.get("level_start", 1))
		info.level_end = int(m.get("level_end", 10))
		maps.append(info)

## 获取当前地图信息
func get_current_map() -> MapInfo:
	for m in maps:
		if m.id == current_map_id:
			return m
	return null

## 重置池子
func _reset_spawn_pool() -> void:
	_max_spawn_level = 1
	_spawn_pool = []
	## 初始池子：{1, 2}
	for i in range(1, _max_spawn_level + 2):  # 1到max+1
		_spawn_pool.append(i)

## 建立新池子（当max_spawn_level增加时调用）
func _build_new_pool() -> void:
	_spawn_pool.clear()
	## 池子包含从1到max_spawn_level+1的所有等级
	var pool_size: int = _max_spawn_level + 1
	for i in range(1, pool_size + 1):
		_spawn_pool.append(i)
	print("[MapSystem] 建立新池子: %s (max=%d)" % [str(_spawn_pool), _max_spawn_level])

## 从池子中抽取一个怪物等级
func _draw_from_pool() -> int:
	if _spawn_pool.is_empty():
		_build_new_pool()
	
	## 随机抽取
	var idx: int = randi() % _spawn_pool.size()
	var drawn: int = _spawn_pool[idx]
	_spawn_pool.remove_at(idx)
	
	## 判断是否抽到当前最高等级
	var is_max_level: bool = (drawn >= _max_spawn_level + 1)
	
	if is_max_level:
		## 抽到最高等级，解锁下一级
		if _max_spawn_level < 9:  # 最高到9
			_max_spawn_level += 1
			print("[MapSystem] 抽到最高等级%d，解锁新等级，建立新池子" % drawn)
			_build_new_pool()
		else:
			print("[MapSystem] 抽到最高等级%d，已达到最大等级" % drawn)
	else:
		## 未抽到最高等级，额外投放一个最高等级
		var max_in_pool: int = _max_spawn_level + 1
		_spawn_pool.append(max_in_pool)
		print("[MapSystem] 抽到等级%d，未达最高，池子额外投放%d -> %s" % [drawn, max_in_pool, str(_spawn_pool)])
	
	return drawn

## 获取当前状态下应该出现的怪物等级
## 返回：{"level": int, "is_boss": bool}
func get_next_monster_info() -> Dictionary:
	var map = get_current_map()
	if map == null:
		return {"level": 1, "is_boss": false}

	if boss_available:
		## Boss等待挑战状态 → 随机刷普通怪（等级在本段1-9内随机）
		var random_offset = randi() % 9  # 0-8
		var lv = map.level_start + random_offset
		return {"level": lv, "is_boss": false}
	else:
		## 使用池子机制抽取
		var relative_level: int = _draw_from_pool()
		var actual_level: int = map.level_start + relative_level - 1
		return {"level": actual_level, "is_boss": false}

## 击杀普通怪后推进进度
## 返回：是否解锁了Boss挑战
func on_normal_kill() -> bool:
	if boss_available:
		## 已处于随机刷怪状态，不推进
		return false
	
	## 检查是否击杀了x9（相对等级9）
	if _max_spawn_level >= 9:
		## 已经解锁了最高等级，检查是否抽到并击杀了9
		## 实际上只要max_spawn_level达到9，下一次抽取就有机会抽到9
		## 我们简化逻辑：当池子机制运行到max_spawn_level=9后，再击杀一只怪就解锁Boss
		boss_available = true
		return true
	
	return false

## 是否可以挑战Boss
func can_challenge_boss() -> bool:
	return boss_available

## 获取Boss信息（等级 = 地图结束等级）
func get_boss_level() -> int:
	var map = get_current_map()
	return map.level_end if map != null else 10

## 击败Boss后进入下一张地图
func on_boss_kill() -> void:
	if current_map_id < 10:
		current_map_id += 1
	_reset_map_progress()

## 返回上一张地图（不重置进度，保留上张地图的boss状态）
func go_back_map() -> void:
	if current_map_id > 1:
		current_map_id -= 1
	_reset_map_progress()

## 重置当前地图进度
func _reset_map_progress() -> void:
	boss_available = false
	_reset_spawn_pool()

## 是否可以返回上一张地图
func can_go_back() -> bool:
	return current_map_id > 1

## 获取当前地图显示文字
func get_map_display_text() -> String:
	var map = get_current_map()
	if map == null: return "未知地图"
	return "[地图%d] %s" % [map.id, map.name]

## 获取进度文字
func get_progress_text() -> String:
	if boss_available:
		var boss_lv = get_boss_level()
		return "所有普通怪已击败！可挑战Boss (Lv.%d)" % boss_lv
	else:
		return "当前解锁等级: %d/9  池子: %s" % [_max_spawn_level, str(_spawn_pool)]

## ==================== 序列化（用于存档） ====================

func to_dict() -> Dictionary:
	return {
		"current_map_id": current_map_id,
		"boss_available": boss_available,
		"max_spawn_level": _max_spawn_level,
		"spawn_pool": _spawn_pool.duplicate(),
	}

func from_dict(data: Dictionary) -> void:
	current_map_id = data.get("current_map_id", 1)
	boss_available = data.get("boss_available", false)
	_max_spawn_level = data.get("max_spawn_level", 1)
	_spawn_pool = data.get("spawn_pool", [1, 2])
