## 战斗模拟器
## 规则：怪物每回合都会反击（只要未死亡）
## 玩家每回合选择：攻击 / 防御 / 洞察
## 怪物标签影响战斗效果
class_name BattleSimulator
extends Node

signal battle_ended(winner_name: String, total_rounds: int)

## 玩家决策枚举
enum Action { ATTACK, DEFEND, INSPECT }

# ── 战斗配置（setup_battle 时设置，战斗中不变）──
var _player_stats: CharacterStats
var _monster: MonsterData
var _equipment: Array[EquipmentData] = []
var _player_defense: float = 0.0
var _player_level: int = 1
var _formula_config: Dictionary = {}
var _crit_rate_cap: float = 1.0
var _overflow_ratio: float = 2.0
var _data_manager: DataManager = null

### ── 运行时状态 ──
var _player_hp: float = 0.0
var _monster_hp: float = 0.0
var _round: int = 0
var _player_crit_this_round: bool = false  ## 记录本回合玩家是否暴击

## 用于外部读取当前回合数
var current_round: int:
	get: return _round

## ─────────────────────────────────────
## 初始化一场新的战斗（切换怪物时调用）
## ─────────────────────────────────────
func setup_battle(
	player_stats: CharacterStats,
	monster: MonsterData,
	equipment: Array[EquipmentData],
	player_defense: float,
	formula_config: Dictionary,
	crit_rate_cap: float = 1.0,
	overflow_ratio: float = 2.0,
	data_manager: DataManager = null
) -> void:
	_player_stats = player_stats
	_monster = monster
	_equipment = equipment
	_player_defense = player_defense
	_player_level = player_stats.level
	_formula_config = formula_config
	_crit_rate_cap = crit_rate_cap
	_overflow_ratio = overflow_ratio
	_data_manager = data_manager
	_round = 0

## ─────────────────────────────────────
## 每次攻击前同步当前 HP
## ─────────────────────────────────────
func sync_state(
	player_hp: float,
	monster_hp: float,
	player_defense: float,
	player_level: int
) -> void:
	_player_hp = player_hp
	_monster_hp = monster_hp
	_player_defense = player_defense
	_player_level = player_level

## ─────────────────────────────────────
## 执行单回合（三选一决策）
## action: ATTACK / DEFEND / INSPECT
## 返回：{round, player_hp, monster_hp, action, results, winner}
## results 是一个描述各阶段结果的数组
## ─────────────────────────────────────
func execute_round(action: int, tag_system: TagSystem, tarot_system: TarotSystem) -> Dictionary:
	if _player_stats == null or _monster == null:
		push_error("[BattleSimulator] 战斗未初始化，无法执行回合")
		return {}

	_round += 1
	_player_crit_this_round = false  ## 重置暴击标记
	var results: Array = []
	var tags: Array[TagSystem.TagInstance] = _monster.tags

	## ── 阶段1：饕餮标签 - 怪物回合开始时回复 ──
	var taotie_heal: float = tag_system.calc_taotie_heal(tags, _monster.hp)
	if taotie_heal > 0.01:
		_monster_hp = minf(_monster_hp + taotie_heal, _monster.hp)
		results.append({"type": "taotie_heal", "amount": taotie_heal})

	## ── 阶段2：玩家决策 ──
	## 防御决策：70%攻击力转为临时防御力，30%攻击力造成伤害
	var total_attack_for_defend: float = 0.0
	var temp_defense_from_attack: float = 0.0
	var remain_atk_for_damage: float = 0.0
	if action == Action.DEFEND:
		total_attack_for_defend = _player_stats.get_total_attack() + _player_stats.tarot_bonus_attack
		for eq: EquipmentData in _equipment:
			if eq != null:
				total_attack_for_defend += eq.get_attack_bonus()
		temp_defense_from_attack = total_attack_for_defend * 0.7
		remain_atk_for_damage = total_attack_for_defend * 0.3
		_player_defense += temp_defense_from_attack
		results.append({"type": "defend_convert", "amount": temp_defense_from_attack})
	
	match action:
		Action.ATTACK:
			## 攻击：正常伤害计算
			var atk_result := DamageFormula.player_attack(
				_player_stats, _monster, _equipment,
				_formula_config, _crit_rate_cap, _overflow_ratio
			)
			## 背水标签：怪物血量低于50%时增加攻击力（这里是怪物攻击玩家时才生效）
			_monster_hp = maxf(_monster_hp - atk_result.final_damage, 0.0)
			## 将DamageResult转换为字典，避免引用问题
			results.append({
				"type": "player_attack",
				"final_damage": atk_result.final_damage,
				"is_crit": atk_result.is_crit,
				"life_steal_heal": atk_result.life_steal_heal,
				"monster_name": _monster.display_name
			})
			## 记录是否暴击（用于天赋效果）
			_player_crit_this_round = atk_result.is_crit

		Action.DEFEND:
			## 防御：使用剩余30%攻击力进行攻击（正常走暴击检测和伤害计算流程）
			var defend_atk: float = remain_atk_for_damage  ## 30%攻击力
			var defend_result := DamageFormula.player_attack_with_custom_atk(
				defend_atk, _player_stats, _monster, _equipment,
				_formula_config, _crit_rate_cap, _overflow_ratio
			)
			_monster_hp = maxf(_monster_hp - defend_result.final_damage, 0.0)
			results.append({
				"type": "defend_attack",
				"final_damage": defend_result.final_damage,
				"is_crit": defend_result.is_crit,
				"life_steal_heal": defend_result.life_steal_heal,
				"monster_name": _monster.display_name
			})
			## 记录是否暴击（用于天赋效果）
			_player_crit_this_round = defend_result.is_crit

		Action.INSPECT:
			## 洞察：令对方失去等同于自身50%防御力的防御力
			var def_loss: float = _player_defense * 0.5
			_monster.defense = maxf(_monster.defense - def_loss, 0.0)
			results.append({"type": "inspect_def_loss", "amount": def_loss, "msg": "[color=#88AAFF][洞察] 怪物失去 %.0f 防御力[/color]" % def_loss})
			
			## 洞察：有自身防御力/对方防御力的概率令对方某一个词条退化一级
			var degrade_prob: float = 0.0
			if _monster.defense + def_loss > 0:
				degrade_prob = _player_defense / (_monster.defense + def_loss)
				degrade_prob = clampf(degrade_prob, 0.0, 1.0)
			if not tags.is_empty() and randf() < degrade_prob:
				var degrade_mult: float = tarot_system.get_magician_degrade_mult()
				var extra_pct: float = tarot_system.get_empress_extra_pct()
				var degrade_result: Dictionary = tag_system.degrade_tags(
					tags, _data_manager, degrade_mult, extra_pct
				)
				if not str(degrade_result.get("msg", "")).is_empty():
					results.append({"type": "inspect_degrade", "msg": degrade_result["msg"]})

			## 魔术师：洞察造成必定暴击伤害（需要经过防御区计算）
			var mag_dmg_result: DamageFormula.DamageResult = tarot_system.calc_magician_damage(
				_player_stats, _monster, _equipment, _formula_config
			)
			if mag_dmg_result.final_damage > 0.01:
				_monster_hp = maxf(_monster_hp - mag_dmg_result.final_damage, 0.0)
				results.append({
					"type": "inspect_magician",
					"msg": "[color=#FF4444][魔术师·洞察] 暴击 %.0f 伤害[/color]" % mag_dmg_result.final_damage,
					"damage": mag_dmg_result.final_damage
				})

			## 皇后：掠夺防御力
			var emp_result: Dictionary = tarot_system.on_inspect_empress(
				_monster.defense, _player_defense
			)
			if emp_result.get("stolen_def", 0.0) > 0.01:
				results.append({"type": "inspect_empress", "msg": emp_result["msg"]})

	## ── 阶段3：怪物反击 ──
	var counter_results: Array = []
	var total_counter_damage: float = 0.0
	var is_defending: bool = (action == Action.DEFEND)

	## 存储怪物属性供外部使用（避免引用过期）
	var monster_attack: float = _monster.attack
	var monster_defense: float = _monster.defense

	if _monster_hp > 0.0:
		## 背水标签：怪物血量低于50%时攻击力倍增
		var monster_hp_ratio: float = _monster_hp / _monster.hp if _monster.hp > 0 else 0.0
		var beishui_mult: float = tag_system.calc_beishui_atk_mult(tags, monster_hp_ratio)

		## 基础反击（使用当前防御，含防御决策转化的临时防御）
		var counter_result := DamageFormula.monster_attack(
			_monster, _player_defense, _player_level, _formula_config
		)
		var counter_dmg: float = counter_result.final_damage * beishui_mult

		## 灵压标签：若防御力>伤害，额外减免
		var lingya_pct: float = tag_system.calc_lingya_reduction(tags)
		if lingya_pct > 0.0 and _player_defense > counter_dmg:
			var lingya_save: float = counter_dmg * lingya_pct
			counter_dmg -= lingya_save
			## 消耗等量怪物防御力
			_monster.defense = maxf(_monster.defense - lingya_save, 0.0)
			counter_results.append("[color=#88AAFF][灵压] 减免%.0f伤害，怪物防御-%.0f[/color]" % [lingya_save, lingya_save])

		total_counter_damage += counter_dmg

		## 狂暴标签：额外反击
		var kuangbao: Dictionary = tag_system.calc_kuangbao_extra_counter(tags)
		var extra_counters: int = 0
		var max_extra: int = int(kuangbao.get("max_extra", 0))
		var kb_chance: float = kuangbao.get("chance", 0.0)
		while extra_counters < max_extra and kb_chance > 0.0 and randf() < kb_chance:
			var extra_counter := DamageFormula.monster_attack(
				_monster, _player_defense, _player_level, _formula_config
			)
			var extra_dmg: float = extra_counter.final_damage * beishui_mult
			total_counter_damage += extra_dmg
			extra_counters += 1
			counter_results.append("[color=#FF6644][狂暴] 额外反击 %.0f[/color]" % extra_dmg)

		_player_hp = maxf(_player_hp - total_counter_damage, 0.0)

		## 变异标签：受击时概率获得新标签
		var mutation: Dictionary = tag_system.check_mutation(tags, _data_manager)
		if mutation.get("triggered", false):
			counter_results.append(str(mutation.get("msg", "")))

		## 堕落标签：反击时有概率禁用玩家下回合一个决策
		var duoluo: Dictionary = tag_system.calc_duoluo_chance(tags)
		if duoluo.get("chance", 0.0) > 0.0 and randf() < duoluo["chance"]:
			## 随机禁用一个决策（优先禁洞察）
			var actions: Array = [Action.INSPECT, Action.DEFEND, Action.ATTACK]
			_monster.disabled_action = actions[randi() % actions.size()] as int
			var disabled_names: Dictionary = {
				Action.INSPECT: "洞察", Action.DEFEND: "防御", Action.ATTACK: "攻击"
			}
			if _monster.disabled_action == Action.INSPECT:
				## 禁用洞察时怪物自身防御+Y%
				var boost: float = duoluo.get("def_boost", 0.0)
				_monster.defense *= (1.0 + boost)
				counter_results.append("[color=#AA44FF][堕落] 禁用玩家%s！怪物防御+%.0f%%[/color]" % [
					disabled_names[_monster.disabled_action], boost * 100])
			else:
				counter_results.append("[color=#AA44FF][堕落] 禁用玩家下回合%s！[/color]" % [
					disabled_names[_monster.disabled_action]])
		else:
			_monster.disabled_action = -1

		results.append({
			"type": "counter",
			"damage": total_counter_damage,
			"beishui_mult": beishui_mult,
			"extra_messages": counter_results,
		})

	## 吸血回血信息从外部处理（main.gd），这里不处理

	## ── 阶段4：判断胜负 ──
	var winner: String = ""
	if _monster_hp <= 0.0:
		## 检查分裂标签
		var revives: int = tag_system.calc_fenlie_revives(tags)
		if revives > 0:
			## 复活！血量减半
			_monster_hp = _monster.hp * 0.5
			results.append({"type": "fenlie_revive", "hp": _monster_hp, "msg": "[color=#FF4444][分裂] 怪物复活！血量恢复至%.0f[/color]" % _monster_hp})
			## 从tags中移除分裂标签（已消耗）
			for i: int in tags.size():
				if tags[i].name == "分裂":
					tags.remove_at(i)
					break
		else:
			winner = _player_stats.display_name
	elif _player_hp <= 0.0:
		winner = _monster.display_name

	if winner != "":
		battle_ended.emit(winner, _round)

	return {
		"round": _round,
		"player_hp": _player_hp,
		"monster_hp": _monster_hp,
		"action": action,
		"results": results,
		"winner": winner,
		"monster_attack": monster_attack,
		"monster_defense": monster_defense,
		"player_crit": _player_crit_this_round,
	}

## ─────────────────────────────────────
## 执行回合并返回 BattleResult 对象（新API）
## ─────────────────────────────────────
func execute_round_result(action: int, tag_system: TagSystem, tarot_system: TarotSystem) -> BattleResult:
	var result: Dictionary = execute_round(action, tag_system, tarot_system)
	return BattleResult.from_legacy_dict(result)
