#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
游戏配表工具 —— 只读 Excel，生成 JSON

═══════════════════════════════════════════════════════════
  python tools/generate_game_configs.py          # 默认运行
  python tools/generate_game_configs.py --verbose  # 带验证输出

  从 game_data.xlsx 读取数据 → 生成 JSON 到 data/config/
  绝不修改 xlsx，绝不覆写，只读。
  如果 Excel 单元格为空（如公式未缓存），直接报错退出。

  被游戏自动调用：main.gd _ready() 会自动执行本脚本。

game_data.xlsx 预期 Sheet：
    玩家属性      —— 全局配置（暴击率上限/溢出系数/等级上限/玩家名称）
    角色等级属性  —— 每级攻击力/生命/防御/暴击率/爆伤（100行）
    角色升级费用  —— 每级升级金币费用（100行）
    伤害公式      —— 防御公式常数等
    Boss配置      —— Boss倍率
    地图配置      —— 10张地图
    怪物属性      —— 100只怪物（含Boss）
    武器强化      —— 武器0~100级属性表
    护甲强化      —— 护甲0~100级属性表
    饰品强化      —— 饰品0~100级属性表
    塔罗牌配置    —— 塔罗牌 + 额外参数区（可选）
    标签配置      —— 8种标签×3品质（白色/蓝色/金色）
    标签掉落规则  —— 按等级/Boss分配标签数量
═══════════════════════════════════════════════════════════
"""

import os, json
from openpyxl import load_workbook

BASE_DIR   = os.path.dirname(os.path.abspath(__file__))
CONFIG_DIR = os.path.join(BASE_DIR, "..", "data", "config")
EXCEL_PATH = os.path.join(CONFIG_DIR, "game_data.xlsx")
os.makedirs(CONFIG_DIR, exist_ok=True)


# ─── 类型安全读取辅助 ───

def _safe_int(v, field=""):
    if v is None:
        raise ValueError(f"字段 [{field}] 的值为空，请检查 game_data.xlsx（可能在 Excel 中打开并保存一次以刷新公式缓存）")
    try:
        return int(v)
    except (TypeError, ValueError):
        raise ValueError(f"字段 [{field}] 的值 {v!r} 无法转换为整数")

def _safe_float(v, field=""):
    if v is None:
        raise ValueError(f"字段 [{field}] 的值为空，请检查 game_data.xlsx（可能在 Excel 中打开并保存一次以刷新公式缓存）")
    try:
        return float(v)
    except (TypeError, ValueError):
        raise ValueError(f"字段 [{field}] 的值 {v!r} 无法转换为数值")

def _safe_str(v, field=""):
    if v is None:
        raise ValueError(f"字段 [{field}] 的值为空，请检查 game_data.xlsx")
    return str(v).strip()

def _save_json(filename, data):
    path = os.path.join(CONFIG_DIR, filename)
    with open(path, "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False, indent=2)
    print(f"[OK] {filename}")


# ═══════════════════════════════════════════════════════════════
# 核心：从 Excel 读取 → 生成 JSON（只读，绝不修改 xlsx）
# ═══════════════════════════════════════════════════════════════

def generate_json_from_excel():
    """只读模式：从 game_data.xlsx 读取数据 → 生成 JSON。绝不修改 Excel。"""
    if not os.path.exists(EXCEL_PATH):
        raise FileNotFoundError(f"找不到 game_data.xlsx：{EXCEL_PATH}")

    wb = load_workbook(EXCEL_PATH, data_only=True)

    required_sheets = [
        "玩家属性", "角色等级属性", "角色升级费用", "伤害公式",
        "Boss配置", "地图配置", "怪物属性", "武器强化",
        "护甲强化", "饰品强化", "标签配置", "标签掉落规则",
        "天赋配置",
    ]
    for s in required_sheets:
        if s not in wb.sheetnames:
            raise FileNotFoundError(
                f"game_data.xlsx 缺少必需的 Sheet: [{s}]\n"
                f"当前包含的 Sheet: {wb.sheetnames}"
            )

    # ── 玩家属性 ────────────────────────────────────────────
    ws_player = wb["玩家属性"]
    player_kv = {}
    for row in ws_player.iter_rows(min_row=3, values_only=True):
        k, v = row[0], row[1]
        if k is not None:
            player_kv[str(k).strip()] = v

    # ── 角色等级属性 ────────────────────────────────────────
    ws_lv_attr = wb["角色等级属性"]
    player_level_table = []
    for row in ws_lv_attr.iter_rows(min_row=3, values_only=True):
        lv = row[0]
        if lv is None: continue
        lv = _safe_int(lv, "等级(角色属性)")
        player_level_table.append({
            "等级":     lv,
            "攻击力":   _safe_float(row[1], f"攻击力(角色Lv{lv})"),
            "生命值":   _safe_float(row[2], f"生命值(角色Lv{lv})"),
            "防御力":   _safe_float(row[3], f"防御力(角色Lv{lv})"),
            "暴击率":   _safe_float(row[4], f"暴击率(角色Lv{lv})"),
            "暴击伤害": _safe_float(row[5], f"暴击伤害(角色Lv{lv})"),
        })
    player_level_table.sort(key=lambda x: x["等级"])

    # ── 角色升级费用 ────────────────────────────────────────
    ws_cost = wb["角色升级费用"]
    level_up_costs = {}
    for row in ws_cost.iter_rows(min_row=3, values_only=True):
        lv, cost = row[0], row[1]
        if lv is not None:
            level_up_costs[_safe_int(lv, "当前等级")] = _safe_int(cost, f"升级费用(Lv{lv})")

    # ── 伤害公式 ────────────────────────────────────────────
    ws_formula = wb["伤害公式"]
    formula_kv = {}
    for row in ws_formula.iter_rows(min_row=2, values_only=True):
        k, v = row[0], row[1]
        if k is not None:
            formula_kv[str(k).strip()] = v

    # ── Boss配置 ────────────────────────────────────────────
    ws_boss = wb["Boss配置"]
    boss_kv = {}
    for row in ws_boss.iter_rows(min_row=2, values_only=True):
        k, v = row[0], row[1]
        if k is not None:
            boss_kv[str(k).strip()] = v

    # ── 地图配置 ────────────────────────────────────────────
    ws_map = wb["地图配置"]
    maps = []
    for row in ws_map.iter_rows(min_row=3, values_only=True):
        if row[0] is None: continue
        maps.append({
            "id":          _safe_int(row[0],   "地图ID"),
            "name":        _safe_str(row[1],   "名称"),
            "theme":       _safe_str(row[2],   "主题"),
            "level_start": _safe_int(row[3],   "等级起"),
            "level_end":   _safe_int(row[4],   "等级止"),
        })

    # ── 怪物属性 ────────────────────────────────────────────
    ws_monster = wb["怪物属性"]
    monsters = []
    for row in ws_monster.iter_rows(min_row=3, values_only=True):
        lv = row[0]
        if lv is None: continue
        lv = _safe_int(lv, "等级")
        monsters.append({
            "等级":    lv,
            "名称":    _safe_str(row[2],   f"名称(Lv{lv})"),
            "生命值":  _safe_int(row[3],   f"生命值(Lv{lv})"),
            "攻击力":  _safe_float(row[4], f"攻击力(Lv{lv})"),
            "防御力":  _safe_float(row[5], f"防御力(Lv{lv})"),
            "金币下限": _safe_int(row[6],  f"金币下限(Lv{lv})"),
            "金币上限": _safe_int(row[7],  f"金币上限(Lv{lv})"),
            "是否Boss": bool(_safe_int(row[8], f"是否Boss(Lv{lv})")),
            "地图":    (lv - 1) // 10 + 1,
        })
    monsters.sort(key=lambda x: x["等级"])

    # ── 武器强化 ────────────────────────────────────────────
    ws_weapon = wb["武器强化"]
    weapon_levels = []
    for row in ws_weapon.iter_rows(min_row=3, values_only=True):
        lv = row[0]
        if lv is None: continue
        lv = _safe_int(lv, "强化等级(武器)")
        weapon_levels.append({
            "等级":  lv,
            "名称":  _safe_str(row[1],   f"名称(武器+{lv})"),
            "攻击力": _safe_int(row[2],  f"攻击力(武器+{lv})"),
            "暴击率": _safe_float(row[3], f"暴击率(武器+{lv})"),
            "吸血率": _safe_float(row[4], f"吸血率(武器+{lv})"),
            "费用":  _safe_int(row[5],   f"费用(武器+{lv})"),
            "成功率": _safe_float(row[6], f"成功率(武器+{lv})"),
        })

    # ── 护甲强化 ────────────────────────────────────────────
    ws_armor = wb["护甲强化"]
    armor_levels = []
    for row in ws_armor.iter_rows(min_row=3, values_only=True):
        lv = row[0]
        if lv is None: continue
        lv = _safe_int(lv, "强化等级(护甲)")
        armor_levels.append({
            "等级":  lv,
            "名称":  _safe_str(row[1],   f"名称(护甲+{lv})"),
            "生命":  _safe_int(row[2],   f"生命(护甲+{lv})"),
            "防御":  _safe_int(row[3],   f"防御(护甲+{lv})"),
            "费用":  _safe_int(row[4],   f"费用(护甲+{lv})"),
            "成功率": _safe_float(row[5], f"成功率(护甲+{lv})"),
        })

    # ── 饰品强化 ────────────────────────────────────────────
    ws_acc = wb["饰品强化"]
    acc_levels = []
    for row in ws_acc.iter_rows(min_row=3, values_only=True):
        lv = row[0]
        if lv is None: continue
        lv = _safe_int(lv, "强化等级(饰品)")
        acc_levels.append({
            "等级":   lv,
            "名称":   _safe_str(row[1],   f"名称(饰品+{lv})"),
            "爆伤加成": _safe_float(row[2], f"爆伤加成(饰品+{lv})"),
            "无视防御": _safe_float(row[3], f"无视防御(饰品+{lv})"),
            "费用":   _safe_int(row[4],   f"费用(饰品+{lv})"),
            "成功率":  _safe_float(row[5], f"成功率(饰品+{lv})"),
        })

    # ── 塔罗牌配置（可选 Sheet）────────────────────────────
    tarot_cards = []
    tarot_extra_params = {}

    if "塔罗牌配置" in wb.sheetnames:
        ws_tarot = wb["塔罗牌配置"]
        _extra_keys = {
            "pope_pity", "wheel_cd", "wheel_ignore",
            "world_atk", "world_hp", "devil_ls_per_lv",
            "emperor_steal_pct", "emperor_steal_def",
            "magician_equip2", "magician_degrade_mult",
            "empress_extra_pct",
            "endless_all_gold",
        }
        for row in ws_tarot.iter_rows(min_row=1, values_only=True):
            if row[0] is not None and str(row[0]).strip() in _extra_keys:
                k = str(row[0]).strip()
                v = row[1]
                if v is not None:
                    try:    tarot_extra_params[k] = float(v)
                    except: pass
        for row in ws_tarot.iter_rows(min_row=4, values_only=True):
            tid = row[0]
            if tid is None: continue
            try:    tid = int(float(tid))
            except: continue
            tname = str(row[1]).strip() if row[1] is not None else ""
            tmpl  = str(row[2]).strip() if row[2] is not None else ""
            thint = str(row[3]).strip() if row[3] is not None else ""
            pk1   = str(row[4]).strip() if row[4] is not None else ""
            pv1   = float(row[5]) if row[5] is not None else 0.0
            pk2   = str(row[6]).strip() if row[6] is not None else ""
            pv2   = float(row[7]) if row[7] is not None and str(row[7]).strip() != "" else 0.0
            params = {}
            if pk1: params[pk1] = pv1
            if pk2: params[pk2] = pv2
            tarot_cards.append({
                "id": tid, "name": tname,
                "desc_template": tmpl, "hint_template": thint,
                "params": params,
            })
        tarot_cards.sort(key=lambda x: x["id"])

    # ── 标签配置 ────────────────────────────────────────────
    ws_tag = wb["标签配置"]
    tag_defs = {}
    for row in ws_tag.iter_rows(min_row=2, values_only=True):
        if row[0] is None: continue
        tid = _safe_int(row[0], "标签ID")
        tname = _safe_str(row[1], f"标签名称(ID{tid})")
        quality = _safe_int(row[2], f"品质(ID{tid})")
        color = _safe_str(row[3], f"品质颜色(ID{tid})")
        desc = _safe_str(row[4], f"参数说明(ID{tid})")
        p1 = row[5] if row[5] is not None else None
        p2 = row[6] if row[6] is not None else None
        p3 = row[7] if row[7] is not None else None
        if isinstance(p1, str) and p1.strip() == "": p1 = None
        if isinstance(p2, str) and p2.strip() == "": p2 = None
        if isinstance(p3, str) and p3.strip() == "": p3 = None
        tag_defs[f"{tname}_{quality}"] = {
            "id": tid, "name": tname, "quality": quality, "color": color,
            "desc": desc,
            "param1": float(p1) if p1 is not None else None,
            "param2": float(p2) if p2 is not None else None,
            "param3": float(p3) if p3 is not None else None,
        }

    # ── 标签掉落规则 ────────────────────────────────────────
    ws_drop = wb["标签掉落规则"]
    tag_drop_rules = []
    for row in ws_drop.iter_rows(min_row=2, values_only=True):
        if row[0] is None: continue
        rule = {
            "min_level": _safe_int(row[0], "最低等级"),
            "max_level": _safe_int(row[1], "最高等级"),
            "is_boss": str(row[2]).strip().lower() in ("true", "1", "是"),
            "white_tags": str(row[3]) if row[3] is not None else "0",
            "blue_tags": str(row[4]) if row[4] is not None else "0",
            "gold_tags": str(row[5]) if row[5] is not None else "0",
        }
        tag_drop_rules.append(rule)

    # ── 天赋配置 ────────────────────────────────────────────
    ws_talent = wb["天赋配置"]
    talents = []
    for row in ws_talent.iter_rows(min_row=2, values_only=True):
        if row[0] is None: continue
        tid = _safe_int(row[0], "天赋ID")
        tname = _safe_str(row[1], f"天赋名称(ID{tid})")
        tdesc = _safe_str(row[2], f"天赋描述(ID{tid})")
        max_quality = _safe_int(row[3], f"最高品质(ID{tid})")
        
        # 参数1
        p1_name = str(row[4]).strip() if row[4] is not None else ""
        p1_white = float(row[5]) if row[5] is not None else 0.0
        p1_blue = float(row[6]) if row[6] is not None else 0.0
        p1_gold = float(row[7]) if row[7] is not None else 0.0
        
        # 参数2
        p2_name = str(row[8]).strip() if row[8] is not None else ""
        p2_white = float(row[9]) if row[9] is not None else 0.0
        p2_blue = float(row[10]) if row[10] is not None else 0.0
        p2_gold = float(row[11]) if row[11] is not None else 0.0
        
        # 参数3
        p3_name = str(row[12]).strip() if row[12] is not None else ""
        p3_white = float(row[13]) if row[13] is not None else 0.0
        p3_blue = float(row[14]) if row[14] is not None else 0.0
        p3_gold = float(row[15]) if row[15] is not None else 0.0
        
        talent_data = {
            "id": tid,
            "name": tname,
            "desc_template": tdesc,
            "max_quality": max_quality,
            "params": {}
        }
        
        if p1_name:
            talent_data["params"][p1_name] = {"white": p1_white, "blue": p1_blue, "gold": p1_gold}
        if p2_name:
            talent_data["params"][p2_name] = {"white": p2_white, "blue": p2_blue, "gold": p2_gold}
        if p3_name:
            talent_data["params"][p3_name] = {"white": p3_white, "blue": p3_blue, "gold": p3_gold}
        
        talents.append(talent_data)

    # ═══ 写入 JSON ═══

    _save_json("tarot_config.json", {
        "cards": tarot_cards,
        "extra_params": tarot_extra_params,
    })

    _save_json("tag_config.json", {
        "tag_defs": tag_defs,
        "drop_rules": tag_drop_rules,
    })

    _save_json("player_level_config.json", {"角色等级表": player_level_table})

    _save_json("game_config.json", {
        "玩家名称":    _safe_str(player_kv.get("玩家名称"),        "玩家名称"),
        "暴击率上限": _safe_float(player_kv.get("暴击率上限"),     "暴击率上限"),
        "暴击率转爆伤系数": _safe_float(player_kv.get("暴击率转爆伤系数"), "暴击率转爆伤系数"),
        "等级上限":   _safe_int(player_kv.get("等级上限"),         "等级上限"),
        "伤害公式": {
            "防御公式常数": _safe_int(formula_kv.get("防御公式常数"),   "防御公式常数"),
            "防御减免上限": _safe_float(formula_kv.get("防御减免上限"), "防御减免上限"),
            "最低伤害":    _safe_float(formula_kv.get("最低伤害"),      "最低伤害"),
        },
        "Boss配置": {
            "生命倍率": _safe_float(boss_kv.get("Boss生命倍率"), "Boss生命倍率"),
            "奖励倍率": _safe_float(boss_kv.get("Boss奖励倍率"), "Boss奖励倍率"),
        },
        "地图列表": maps,
    })

    _save_json("level_up_cost.json", {"升级费用表": level_up_costs})
    _save_json("monster_config.json", {"怪物列表": monsters})
    _save_json("equipment_config.json", {
        "武器等级表": weapon_levels,
        "护甲等级表": armor_levels,
        "饰品等级表": acc_levels,
        "最大等级":   100,
    })
    
    _save_json("talent_config.json", {
        "talents": talents,
    })


# ═══════════════════════════════════════════════════════════════
# 主入口
# ═══════════════════════════════════════════════════════════════
if __name__ == "__main__":
    import argparse
    parser = argparse.ArgumentParser(description="游戏配表工具（只读 Excel → 生成 JSON）")
    parser.add_argument("--verbose", action="store_true", help="输出详细验证信息")
    args = parser.parse_args()

    print("── 从 game_data.xlsx 生成 JSON（只读，不修改 Excel）──")
    generate_json_from_excel()

    if args.verbose:
        print("\n── 验证怪物数据 ──")
        monster_json = json.load(open(os.path.join(CONFIG_DIR, "monster_config.json"), encoding="utf-8"))
        ml = monster_json["怪物列表"]
        bosses = [m for m in ml if m["是否Boss"]]
        print(f"  怪物总数: {len(ml)}，Boss数量: {len(bosses)}")
        for lv in [1, 10, 20, 30, 50, 60, 100]:
            m = next((x for x in ml if x["等级"] == lv), None)
            if m:
                tag = "★BOSS" if m["是否Boss"] else "     "
                print(f"  Lv{lv:3d} {tag} {m['名称']:<25} HP={m['生命值']:>10}  ATK={m['攻击力']:>8}  DEF={m['防御力']:>7}  金币={m['金币下限']:>8}~{m['金币上限']:>10}")

        print("\n── 验证升级费用 ──")
        cost_json = json.load(open(os.path.join(CONFIG_DIR, "level_up_cost.json"), encoding="utf-8"))
        ct = cost_json["升级费用表"]
        for lv in [1, 10, 50, 99]:
            print(f"  Lv{lv}→Lv{lv+1}: {ct.get(str(lv), ct.get(lv, '?'))}G")

    print(f"[DONE] JSON 已生成至 {CONFIG_DIR}")
