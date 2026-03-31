## 塔罗牌状态资源
## 职责：集中管理所有塔罗牌的累积状态和标志
class_name TarotState
extends Resource

# ─────────────────────────────────────────────
# 累积器（击杀/失败累积的永久属性）
# ─────────────────────────────────────────────
@export var death_bonus_attack: float = 0.0          ## 死神：击杀累积攻击
@export var hanged_bonus_hp: float = 0.0             ## 倒吊人：击杀累积生命
@export var judgement_bonus_crit_dmg: float = 0.0    ## 审判：击杀累积爆伤

## 命运之轮：失败累积属性
@export var wheel_fail_count: int = 0
@export var wheel_bonus_attack: float = 0.0
@export var wheel_bonus_hp: float = 0.0
@export var wheel_bonus_crit_dmg: float = 0.0
@export var wheel_bonus_ignore_def: float = 0.0

## 教皇：偷取攻击累积
@export var hierophant_pity_counter: int = 0         ## 保底计数
@export var hierophant_total_stolen: float = 0.0     ## 累积偷取

## 正义：掉血累积攻击
@export var justice_hp_lost_accumulated: float = 0.0 ## 已损失HP
@export var justice_total_bonus: float = 0.0         ## 累积攻击加成
@export var justice_hp_debt: float = 0.0             ## 欠HP（未结算）

## 皇帝：掠夺防御累积
@export var emperor_total_def_stolen: float = 0.0    ## 累积掠夺防御

## 皇后：掠夺防御累积
@export var empress_total_def_stolen: float = 0.0    ## 皇后掠夺防御

# ─────────────────────────────────────────────
# 标志（一次性/开关状态）
# ─────────────────────────────────────────────
@export var sun_revive_available: bool = false       ## 太阳：复活是否可用（默认false，获得太阳牌后设为true）
@export var emperor_revive_available: bool = false   ## 皇帝：复活是否可用
@export var star_extra_draw_used: bool = false       ## 星星：额外抽卡是否已用

# ─────────────────────────────────────────────
# 计数器
# ─────────────────────────────────────────────
@export var kill_count: int = 0                      ## 击杀计数（用于塔罗触发）
@export var consecutive_fails: int = 0               ## 连续失败次数
@export var triggered_levels: Array[int] = []        ## 已触发塔罗牌的等级

# ─────────────────────────────────────────────
# 方法
# ─────────────────────────────────────────────

## 获取死神累积攻击
func get_death_bonus() -> float:
    return death_bonus_attack

## 获取倒吊人累积生命
func get_hanged_bonus() -> float:
    return hanged_bonus_hp

## 获取审判累积爆伤
func get_judgement_bonus() -> float:
    return judgement_bonus_crit_dmg

## 获取命运之轮总加成（返回字典）
func get_wheel_bonus() -> Dictionary:
    return {
        "attack": wheel_bonus_attack,
        "hp": wheel_bonus_hp,
        "crit_dmg": wheel_bonus_crit_dmg,
        "ignore_def": wheel_bonus_ignore_def,
    }

## 获取教皇偷取的总攻击
func get_hierophant_bonus() -> float:
    return hierophant_total_stolen

## 检查教皇保底是否就绪（假设阈值是5次）
func is_hierophant_pity_ready() -> bool:
    return hierophant_pity_counter >= 5

## 获取正义累积攻击
func get_justice_bonus() -> float:
    return justice_total_bonus

## 获取皇帝掠夺防御
func get_emperor_bonus() -> float:
    return emperor_total_def_stolen

## 获取总攻击加成（静态部分，不含实时计算）
func get_total_static_attack_bonus() -> float:
    return death_bonus_attack + wheel_bonus_attack + hierophant_total_stolen + justice_total_bonus

## 获取总生命加成
func get_total_static_hp_bonus() -> float:
    return hanged_bonus_hp + wheel_bonus_hp

## 获取总爆伤加成
func get_total_static_crit_dmg_bonus() -> float:
    return judgement_bonus_crit_dmg + wheel_bonus_crit_dmg

## 获取总无视防御加成
func get_total_static_ignore_def_bonus() -> float:
    return wheel_bonus_ignore_def + emperor_total_def_stolen

## 重置（新游戏时使用）
func reset() -> void:
    death_bonus_attack = 0.0
    hanged_bonus_hp = 0.0
    judgement_bonus_crit_dmg = 0.0
    wheel_fail_count = 0
    wheel_bonus_attack = 0.0
    wheel_bonus_hp = 0.0
    wheel_bonus_crit_dmg = 0.0
    wheel_bonus_ignore_def = 0.0
    hierophant_pity_counter = 0
    hierophant_total_stolen = 0.0
    justice_hp_lost_accumulated = 0.0
    justice_total_bonus = 0.0
    justice_hp_debt = 0.0
    emperor_total_def_stolen = 0.0
    empress_total_def_stolen = 0.0
    sun_revive_available = false
    emperor_revive_available = false
    star_extra_draw_used = false
    kill_count = 0
    consecutive_fails = 0
    triggered_levels = []

## 序列化为字典（用于保存）
func to_dict() -> Dictionary:
    return {
        "death_bonus_attack": death_bonus_attack,
        "hanged_bonus_hp": hanged_bonus_hp,
        "judgement_bonus_crit_dmg": judgement_bonus_crit_dmg,
        "wheel_fail_count": wheel_fail_count,
        "wheel_bonus_attack": wheel_bonus_attack,
        "wheel_bonus_hp": wheel_bonus_hp,
        "wheel_bonus_crit_dmg": wheel_bonus_crit_dmg,
        "wheel_bonus_ignore_def": wheel_bonus_ignore_def,
        "hierophant_pity_counter": hierophant_pity_counter,
        "hierophant_total_stolen": hierophant_total_stolen,
        "justice_hp_lost_accumulated": justice_hp_lost_accumulated,
        "justice_total_bonus": justice_total_bonus,
        "justice_hp_debt": justice_hp_debt,
        "emperor_total_def_stolen": emperor_total_def_stolen,
        "empress_total_def_stolen": empress_total_def_stolen,
        "sun_revive_available": sun_revive_available,
        "emperor_revive_available": emperor_revive_available,
        "star_extra_draw_used": star_extra_draw_used,
        "kill_count": kill_count,
        "consecutive_fails": consecutive_fails,
        "triggered_levels": triggered_levels,
    }

## 从字典加载（用于读档）
func from_dict(data: Dictionary) -> void:
    death_bonus_attack = data.get("death_bonus_attack", 0.0)
    hanged_bonus_hp = data.get("hanged_bonus_hp", 0.0)
    judgement_bonus_crit_dmg = data.get("judgement_bonus_crit_dmg", 0.0)
    wheel_fail_count = data.get("wheel_fail_count", 0)
    wheel_bonus_attack = data.get("wheel_bonus_attack", 0.0)
    wheel_bonus_hp = data.get("wheel_bonus_hp", 0.0)
    wheel_bonus_crit_dmg = data.get("wheel_bonus_crit_dmg", 0.0)
    wheel_bonus_ignore_def = data.get("wheel_bonus_ignore_def", 0.0)
    hierophant_pity_counter = data.get("hierophant_pity_counter", 0)
    hierophant_total_stolen = data.get("hierophant_total_stolen", 0.0)
    justice_hp_lost_accumulated = data.get("justice_hp_lost_accumulated", 0.0)
    justice_total_bonus = data.get("justice_total_bonus", 0.0)
    justice_hp_debt = data.get("justice_hp_debt", 0.0)
    emperor_total_def_stolen = data.get("emperor_total_def_stolen", 0.0)
    empress_total_def_stolen = data.get("empress_total_def_stolen", 0.0)
    sun_revive_available = data.get("sun_revive_available", false)
    emperor_revive_available = data.get("emperor_revive_available", false)
    star_extra_draw_used = data.get("star_extra_draw_used", false)
    kill_count = data.get("kill_count", 0)
    consecutive_fails = data.get("consecutive_fails", 0)
    triggered_levels = data.get("triggered_levels", [])
