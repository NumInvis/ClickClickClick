## 标签系统 - 管理怪物的标签效果
## 怪物拥有0~N个标签，每个标签有品质（白/蓝/金）和效果
## 洞察操作可以退化标签（高品质→低品质→消失）
## 变异标签：受击时有概率获得随机白色标签（重复则升级）
class_name TagSystem
extends Node

## 标签品质
enum Quality { WHITE = 0, BLUE = 1, GOLD = 2 }
const QUALITY_NAMES: Array[String] = ["白色", "蓝色", "金色"]
const QUALITY_COLORS: Array[String] = ["#CCCCCC", "#4488FF", "#FFD700"]

## 标签名称枚举（配表id-1 映射，方便代码中引用）
## 饕餮=1~3, 背水=4~6, 强欲=7~9, 狂暴=10~12
## 分裂=13~15, 变异=16~18, 灵压=19~21, 堕落=22~24
enum TagName {
	TAO_TIE = 1,
	BEI_SHUI = 2,
	QIANG_YU = 3,
	KUANG_BAO = 4,
	FEN_LIE = 5,
	BIAN_YI = 6,
	LING_YA = 7,
	DUO_LUO = 8,
}

## 标签实例：一个怪物拥有的某个标签
class TagInstance:
	var tag_id: int       ## 配表中的id（1~24）
	var name: String      ## 标签名
	var quality: int      ## 品品质 0/1/2
	var color: String     ## 颜色标识
	var desc: String      ## 效果描述
	var param1: float     ## 参数1
	var param2: float     ## 参数2
	var param3: float     ## 参数3

	## 从配表字典创建
	static func from_dict(d: Dictionary) -> TagInstance:
		var t := TagInstance.new()
		t.tag_id  = int(d.get("id", 0))
		t.name    = str(d.get("name", "未知"))
		t.quality = int(d.get("quality", 0))
		t.color   = str(d.get("color", "white"))
		t.desc    = str(d.get("desc", ""))
		t.param1  = float(d["param1"]) if d.get("param1") != null else 0.0
		t.param2  = float(d["param2"]) if d.get("param2") != null else 0.0
		t.param3  = float(d["param3"]) if d.get("param3") != null else 0.0
		return t

	## 获取显示文本（BBCode）
	func get_display_text() -> String:
		var color_code: String = QUALITY_COLORS[quality] if quality < QUALITY_COLORS.size() else "#FFFFFF"
		return "[color=%s][%s·%s][/color]" % [color_code, name, QUALITY_NAMES[quality]]

## ═══════════════════════════════════════════════════════════
## 标签生成（根据掉落规则为怪物生成标签）
## ═══════════════════════════════════════════════════════════

## 为怪物生成初始标签（怪物出现时调用一次）
func generate_tags_for_monster(monster_level: int, is_boss: bool, dm: DataManager) -> Array[TagInstance]:
	var tags: Array[TagInstance] = []
	if dm._tag_defs_table.is_empty():
		return tags

	var rule: Dictionary = dm.get_tag_drop_rule(monster_level, is_boss)
	if rule.is_empty():
		return tags

	## 解析 "1-2" 格式为范围
	var white_count: int = _parse_tag_count(str(rule.get("white_tags", "0")))
	var blue_count: int  = _parse_tag_count(str(rule.get("blue_tags", "0")))
	var gold_count: int  = _parse_tag_count(str(rule.get("gold_tags", "0")))

	## 无尽长阶：所有怪物获得全部金色标签（endless_all_gold 参数）
	if dm._tag_config.get("extra_params", {}).get("endless_all_gold", 0.0) > 0.5:
		white_count = 0
		blue_count = 0
		gold_count = 8

	## 按品质随机选取标签
	tags.append_array(_pick_tags(dm, Quality.WHITE, white_count))
	tags.append_array(_pick_tags(dm, Quality.BLUE, blue_count))
	tags.append_array(_pick_tags(dm, Quality.GOLD, gold_count))

	return tags

## 解析 "0", "1", "1-2", "2-3" 等格式，返回随机值
func _parse_tag_count(s: String) -> int:
	s = s.strip_edges()
	if s.is_empty() or s == "0":
		return 0
	if "-" in s:
		var parts: PackedStringArray = s.split("-")
		if parts.size() == 2:
			var lo: int = int(parts[0])
			var hi: int = int(parts[1])
			return randi_range(maxi(lo, 0), maxi(hi, lo))
	return int(s)

## 从指定品质中随机选取不重复的标签
func _pick_tags(dm: DataManager, quality: int, count: int) -> Array[TagInstance]:
	var result: Array[TagInstance] = []
	if count <= 0:
		return result
	var pool: Array = dm.get_tags_by_quality(quality)
	if pool.is_empty():
		return result
	pool.shuffle()
	for i in mini(count, pool.size()):
		result.append(TagInstance.from_dict(pool[i]))
	return result

## ═══════════════════════════════════════════════════════════
## 标签退化（洞察操作）
## ═══════════════════════════════════════════════════════════

## 对怪物的标签执行退化操作
## 返回：{ "degraded": Array[TagInstance], "removed": Array[String], "msg": String }
## 退化规则：金色→蓝色→白色→消失
## degrade_extra_pct: 额外退化一个标签的概率（小数，如0.5=50%）
func degrade_tags(
	tags: Array[TagInstance],
	dm: DataManager,
	degrade_mult: float = 1.0,
	degrade_extra_pct: float = 0.0
) -> Dictionary:
	var degraded: Array[TagInstance] = []
	var removed: Array[String] = []
	var messages: Array[String] = []

	if tags.is_empty():
		return {"degraded": degraded, "removed": removed, "msg": ""}

	## 基础退化概率：30% × degrade_mult
	var base_prob: float = 0.3 * degrade_mult
	if randf() > base_prob:
		return {"degraded": degraded, "removed": removed, "msg": ""}

	## 退化一个随机标签
	var target_idx: int = randi() % tags.size()
	var tag: TagInstance = tags[target_idx]
	var old_quality: int = tag.quality

	if tag.quality > Quality.WHITE:
		## 退化为低一品质
		var new_quality: int = tag.quality - 1
		## 查找同标签名的低品质定义
		var new_def: Dictionary = _find_tag_def(dm, tag.name, new_quality)
		if not new_def.is_empty():
			tags[target_idx] = TagInstance.from_dict(new_def)
			messages.append("[color=#88AAFF][洞察] %s退化为%s[/color]" % [
				tag.get_display_text(), tags[target_idx].get_display_text()])
			degraded.append(tags[target_idx])
		else:
			## 找不到低品质定义，直接移除
			tags.remove_at(target_idx)
			messages.append("[color=#88AAFF][洞察] %s被消除[/color]" % tag.get_display_text())
			removed.append(tag.name)
	else:
		## 白色品质，直接消失
		tags.remove_at(target_idx)
		messages.append("[color=#88AAFF][洞察] %s被消除[/color]" % tag.get_display_text())
		removed.append(tag.name)

	## 额外退化概率（皇后牌效果）
	if degrade_extra_pct > 0.0 and randf() < degrade_extra_pct and not tags.is_empty():
		var extra_idx: int = randi() % tags.size()
		var extra_tag: TagInstance = tags[extra_idx]
		if extra_tag.quality > Quality.WHITE:
			var new_q: int = extra_tag.quality - 1
			var new_def2: Dictionary = _find_tag_def(dm, extra_tag.name, new_q)
			if not new_def2.is_empty():
				tags[extra_idx] = TagInstance.from_dict(new_def2)
				messages.append("[color=#FFD700][洞察·皇后] %s额外退化为%s[/color]" % [
					extra_tag.get_display_text(), tags[extra_idx].get_display_text()])
				degraded.append(tags[extra_idx])
			else:
				tags.remove_at(extra_idx)
				messages.append("[color=#FFD700][洞察·皇后] %s被消除[/color]" % extra_tag.get_display_text())
				removed.append(extra_tag.name)
		else:
			tags.remove_at(extra_idx)
			messages.append("[color=#FFD700][洞察·皇后] %s被消除[/color]" % extra_tag.get_display_text())
			removed.append(extra_tag.name)

	return {
		"degraded": degraded,
		"removed": removed,
		"msg": "\n".join(messages),
	}

## 查找指定标签名和品质的定义
func _find_tag_def(dm: DataManager, tag_name: String, quality: int) -> Dictionary:
	for tid: int in dm._tag_defs_table.keys():
		var td: Dictionary = dm._tag_defs_table[tid]
		if str(td["name"]) == tag_name and int(td["quality"]) == quality:
			return td
	return {}

## ═══════════════════════════════════════════════════════════
## 变异标签效果（受击时触发）
## ═══════════════════════════════════════════════════════════

## 受击时检查变异标签，返回是否触发了变异
## 变异效果：随机获得一个白色标签，如果已有同名标签则升级
## 返回：{ "triggered": bool, "msg": String, "new_tag": TagInstance or null }
func check_mutation(tags: Array[TagInstance], dm: DataManager) -> Dictionary:
	## 检查是否有变异标签
	var mutation_tag: TagInstance = null
	var mutation_chance: float = 0.0
	for t: TagInstance in tags:
		if t.name == "变异":
			mutation_tag = t
			mutation_chance = t.param1  ## 变异概率
			break

	if mutation_tag == null or randf() > mutation_chance:
		return {"triggered": false, "msg": "", "new_tag": null}

	## 触发变异：随机选一个白色标签
	var white_pool: Array = dm.get_tags_by_quality(Quality.WHITE)
	if white_pool.is_empty():
		return {"triggered": false, "msg": "", "new_tag": null}

	var chosen: Dictionary = white_pool[randi() % white_pool.size()]
	var chosen_name: String = str(chosen["name"])

	## 检查是否已有同名标签
	for i: int in tags.size():
		if tags[i].name == chosen_name:
			var existing: TagInstance = tags[i]
			if existing.quality < Quality.GOLD:
				## 升级！
				var new_q: int = existing.quality + 1
				var up_def: Dictionary = _find_tag_def(dm, chosen_name, new_q)
				if not up_def.is_empty():
					tags[i] = TagInstance.from_dict(up_def)
					return {
						"triggered": true,
						"msg": "[color=#AA44FF][变异] %s升级为%s！[/color]" % [
							existing.get_display_text(), tags[i].get_display_text()],
						"new_tag": tags[i],
					}
			## 已是金色或找不到更高品质，不变化
			return {"triggered": false, "msg": "", "new_tag": null}

	## 没有同名标签，直接添加
	var new_tag: TagInstance = TagInstance.from_dict(chosen)
	tags.append(new_tag)
	return {
		"triggered": true,
		"msg": "[color=#AA44FF][变异] 获得新标签%s！[/color]" % new_tag.get_display_text(),
		"new_tag": new_tag,
	}

## ═══════════════════════════════════════════════════════════
## 标签效果计算（在战斗中使用）
## ═══════════════════════════════════════════════════════════

## 饕餮：每回合回复 param1% 最大生命值
func calc_taotie_heal(tags: Array[TagInstance], monster_max_hp: float) -> float:
	var best: TagInstance = _find_best_tag(tags, "饕餮")
	if best == null: return 0.0
	return monster_max_hp * best.param1

## 背水：血量低于50%时攻击力增加 param1%
func calc_beishui_atk_mult(tags: Array[TagInstance], monster_hp_ratio: float) -> float:
	## monster_hp_ratio: 当前HP/最大HP (0.0~1.0)
	if monster_hp_ratio >= 0.5:
		return 1.0
	var best: TagInstance = _find_best_tag(tags, "背水")
	if best == null: return 1.0
	return 1.0 + best.param1

## 强欲：生命值增加 param1%，击败后额外获得 param2% 金币
func calc_qiangyu_hp_mult(tags: Array[TagInstance]) -> float:
	var best: TagInstance = _find_best_tag(tags, "强欲")
	if best == null: return 1.0
	return 1.0 + best.param1

func calc_qiangyu_gold_mult(tags: Array[TagInstance]) -> float:
	var best: TagInstance = _find_best_tag(tags, "强欲")
	if best == null: return 1.0
	return 1.0 + best.param2

## 狂暴：反击时有 param1 概率额外反击一次（param2=最大连续次数）
func calc_kuangbao_extra_counter(tags: Array[TagInstance]) -> Dictionary:
	var best: TagInstance = _find_best_tag(tags, "狂暴")
	if best == null:
		return {"chance": 0.0, "max_extra": 0}
	return {"chance": best.param1, "max_extra": int(best.param2)}

## 分裂：死亡时复活 param1 次，每次血量减半
func calc_fenlie_revives(tags: Array[TagInstance]) -> int:
	var best: TagInstance = _find_best_tag(tags, "分裂")
	if best == null: return 0
	return int(best.param1)

## 灵压：受击时若防御力>伤害，减免 param1% 伤害并消耗等量防御力
func calc_lingya_reduction(tags: Array[TagInstance]) -> float:
	var best: TagInstance = _find_best_tag(tags, "灵压")
	if best == null: return 0.0
	return best.param1

## 堕落：反击时有 param1 概率禁用玩家一个决策；若禁洞察则自身防御+param2%
func calc_duoluo_chance(tags: Array[TagInstance]) -> Dictionary:
	var best: TagInstance = _find_best_tag(tags, "堕落")
	if best == null:
		return {"chance": 0.0, "def_boost": 0.0}
	return {"chance": best.param1, "def_boost": best.param2}

## 检查怪物是否有指定名称的标签
func has_tag(tags: Array[TagInstance], tag_name: String) -> bool:
	for t: TagInstance in tags:
		if t.name == tag_name:
			return true
	return false

## 找到最高品质的指定标签
func _find_best_tag(tags: Array[TagInstance], tag_name: String) -> TagInstance:
	var best: TagInstance = null
	for t: TagInstance in tags:
		if t.name == tag_name:
			if best == null or t.quality > best.quality:
				best = t
	return best

## ═══════════════════════════════════════════════════════════
## UI：生成标签列表显示文本
## ═══════════════════════════════════════════════════════════

## 只展示词条本身，不显示说明（说明通过鼠标悬浮tooltip显示）
func get_tags_bbcode(tags: Array[TagInstance]) -> String:
	if tags.is_empty():
		return "[color=#666666]无标签[/color]"
	var parts: Array[String] = []
	for t: TagInstance in tags:
		parts.append(t.get_display_text())
	return " ".join(parts)

## 获取标签详细说明（用于tooltip）
func get_tag_tooltip(t: TagInstance) -> String:
	var color_code: String = QUALITY_COLORS[t.quality] if t.quality < QUALITY_COLORS.size() else "#FFFFFF"
	var effect_desc: String = _get_tag_effect_desc(t)
	return "[color=%s][%s·%s][/color]\n%s" % [color_code, t.name, QUALITY_NAMES[t.quality], effect_desc]

## 获取所有标签的tooltip文本
func get_tags_tooltip_text(tags: Array[TagInstance]) -> String:
	if tags.is_empty():
		return "怪物没有特殊标签"
	var parts: Array[String] = []
	for t: TagInstance in tags:
		parts.append(get_tag_tooltip(t))
	return "\n\n".join(parts)

## 获取标签效果简短描述（替换参数）
func _get_tag_effect_desc(t: TagInstance) -> String:
	var s: String = t.desc
	s = s.replace("X", "%.0f%%" % (t.param1 * 100))
	if t.param2 > 0:
		s = s.replace("Y", "%.0f%%" % (t.param2 * 100))
	return s
