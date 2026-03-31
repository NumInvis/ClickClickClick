#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
向game_data.xlsx添加天赋配置sheet
运行一次即可，安全添加，不会覆盖已有数据
"""

import os
from openpyxl import load_workbook
from openpyxl.styles import Font, Alignment, PatternFill

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
CONFIG_DIR = os.path.join(BASE_DIR, "..", "data", "config")
EXCEL_PATH = os.path.join(CONFIG_DIR, "game_data.xlsx")

def add_talent_sheet():
    """添加天赋配置sheet到Excel"""
    if not os.path.exists(EXCEL_PATH):
        raise FileNotFoundError(f"找不到 game_data.xlsx：{EXCEL_PATH}")
    
    wb = load_workbook(EXCEL_PATH)
    
    # 如果已存在则删除重建（因为数据结构变了）
    if "天赋配置" in wb.sheetnames:
        del wb["天赋配置"]
        print("[INFO] 删除旧的天赋配置sheet，重新创建")
    
    # 创建新sheet
    ws = wb.create_sheet("天赋配置")
    
    # 设置列宽
    ws.column_dimensions['A'].width = 12  # id
    ws.column_dimensions['B'].width = 15  # 名称
    ws.column_dimensions['C'].width = 50  # 描述模板（包含白/蓝/金三种品质）
    ws.column_dimensions['D'].width = 15  # 品质(0=白,1=蓝,2=金)
    ws.column_dimensions['E'].width = 12  # 参数1名
    ws.column_dimensions['F'].width = 12  # 参数1值(白)
    ws.column_dimensions['G'].width = 12  # 参数1值(蓝)
    ws.column_dimensions['H'].width = 12  # 参数1值(金)
    ws.column_dimensions['I'].width = 12  # 参数2名
    ws.column_dimensions['J'].width = 12  # 参数2值(白)
    ws.column_dimensions['K'].width = 12  # 参数2值(蓝)
    ws.column_dimensions['L'].width = 12  # 参数2值(金)
    
    # 标题行样式
    header_fill = PatternFill(start_color="4472C4", end_color="4472C4", fill_type="solid")
    header_font = Font(bold=True, color="FFFFFF")
    
    # 写入标题行
    headers = ["id", "名称", "描述模板", "品质", "参数1名", "白值", "蓝值", "金值", "参数2名", "白值", "蓝值", "金值"]
    for col, header in enumerate(headers, 1):
        cell = ws.cell(row=1, column=col, value=header)
        cell.fill = header_fill
        cell.font = header_font
        cell.alignment = Alignment(horizontal="center")
    
    # 12个天赋数据，每个有白/蓝/金三种品质
    # id, 名称, 描述模板, 品质(最高), 参数1名, 白值, 蓝值, 金值, 参数2名, 白值, 蓝值, 金值
    talents = [
        # 1. 诸神宠爱：额外获得金币
        [1, "诸神宠爱", "额外获得{val1}%金币", 2, "gold_pct", 10, 20, 30, "", 0, 0, 0],
        # 2. 书香世家：升级所需金币减少
        [2, "书香世家", "升级所需金币减少{val1}%", 2, "level_cost_reduce", 20, 30, 40, "", 0, 0, 0],
        # 3. 穿越者：获得回城机会
        [3, "穿越者", "获得{val1}次回到上张地图的机会", 2, "back_charges", 1, 2, 3, "", 0, 0, 0],
        # 4. 君临天下：进入新地图升级
        [4, "君临天下", "每次进入新地图，自身等级和所有装备均立刻升一级", 0, "", 0, 0, 0, "", 0, 0, 0],
        # 5. 命定之人：开局获得塔罗牌
        [5, "命定之人", "开局随机获得{val1}张塔罗牌", 2, "tarot_count", 1, 2, 3, "", 0, 0, 0],
        # 6. 无法定义：攻击退化标签
        [6, "无法定义", "每次攻击有{val1}%概率令对方某一个标签退化一级", 2, "degrade_chance", 10, 20, 30, "", 0, 0, 0],
        # 7. 死战不退：隐藏防御洞察UI，攻击力提升
        [7, "死战不退", "无法主动选择防御和洞察，攻击力提升{val1}%", 2, "atk_boost_pct", 10, 20, 30, "", 0, 0, 0],
        # 8. 举棋不定：随机决策，额外伤害
        [8, "举棋不定", "50%概率随机变成另一种决策，额外造成{val1}%攻击力伤害", 2, "extra_dmg_pct", 30, 40, 50, "", 0, 0, 0],
        # 9. 魔法少女：洞察永久提升属性
        [9, "魔法少女", "洞察永久提高{val1}攻/{val2}防/10生命，无法主动升级武器", 2, "atk_per_inspect", 2, 3, 4, "def_per_inspect", 1, 1, 1],
        # 10. 玉玉症：决策掉血，转化属性
        [10, "玉玉症", "每次决策损失{val1}%生命，每损失100生命提高1防御和1金币", 2, "hp_loss_pct", 3, 4, 5, "", 0, 0, 0],
        # 11. 剑心通明：金币换暴击爆伤
        [11, "剑心通明", "金币减少{val1}%，获得{val2}%暴击率和暴击伤害，暴击永久+2攻", 2, "gold_reduce_pct", 10, 15, 20, "crit_stats_pct", 12, 15, 18],
        # 12. 身残志坚：攻防减少，装备等级补偿
        [12, "身残志坚", "攻防减少{val1}%，武器等级每级+{val2}%攻击，护甲每级+{val3}%防御", 2, "stat_reduce_pct", 20, 30, 40, "weapon_bonus_pct", 1, 1, 1],
    ]
    
    # 身残志坚有第三个参数
    # 需要特殊处理，添加第三参数列
    ws.column_dimensions['M'].width = 12  # 参数3名
    ws.column_dimensions['N'].width = 12  # 参数3值(白)
    ws.column_dimensions['O'].width = 12  # 参数3值(蓝)
    ws.column_dimensions['P'].width = 12  # 参数3值(金)
    
    # 更新标题行
    ws.cell(row=1, column=13, value="参数3名").fill = header_fill
    ws.cell(row=1, column=13).font = header_font
    ws.cell(row=1, column=14, value="白值").fill = header_fill
    ws.cell(row=1, column=14).font = header_font
    ws.cell(row=1, column=15, value="蓝值").fill = header_fill
    ws.cell(row=1, column=15).font = header_font
    ws.cell(row=1, column=16, value="金值").fill = header_fill
    ws.cell(row=1, column=16).font = header_font
    
    # 更新天赋数据，添加第三参数
    talents = [
        # 1. 诸神宠爱：额外获得金币
        [1, "诸神宠爱", "额外获得{val1}%金币", 2, "gold_pct", 10, 20, 30, "", 0, 0, 0, "", 0, 0, 0],
        # 2. 书香世家：升级所需金币减少
        [2, "书香世家", "升级所需金币减少{val1}%", 2, "level_cost_reduce", 20, 30, 40, "", 0, 0, 0, "", 0, 0, 0],
        # 3. 穿越者：获得回城机会
        [3, "穿越者", "获得{val1}次回到上张地图的机会", 2, "back_charges", 1, 2, 3, "", 0, 0, 0, "", 0, 0, 0],
        # 4. 君临天下：进入新地图升级
        [4, "君临天下", "每次进入新地图，自身等级和所有装备均立刻升一级", 0, "", 0, 0, 0, "", 0, 0, 0, "", 0, 0, 0],
        # 5. 命定之人：开局获得塔罗牌
        [5, "命定之人", "开局随机获得{val1}张塔罗牌", 2, "tarot_count", 1, 2, 3, "", 0, 0, 0, "", 0, 0, 0],
        # 6. 无法定义：攻击退化标签
        [6, "无法定义", "每次攻击有{val1}%概率令对方某一个标签退化一级", 2, "degrade_chance", 10, 20, 30, "", 0, 0, 0, "", 0, 0, 0],
        # 7. 死战不退：隐藏防御洞察UI，攻击力提升
        [7, "死战不退", "无法主动选择防御和洞察，攻击力提升{val1}%", 2, "atk_boost_pct", 10, 20, 30, "", 0, 0, 0, "", 0, 0, 0],
        # 8. 举棋不定：随机决策，额外伤害
        [8, "举棋不定", "50%概率随机变成另一种决策，额外造成{val1}%攻击力伤害", 2, "extra_dmg_pct", 30, 40, 50, "", 0, 0, 0, "", 0, 0, 0],
        # 9. 魔法少女：洞察永久提升属性
        [9, "魔法少女", "洞察永久提高{val1}攻/{val2}防/10生命，无法主动升级武器", 2, "atk_per_inspect", 2, 3, 4, "def_per_inspect", 1, 1, 1, "hp_per_inspect", 10, 15, 20],
        # 10. 玉玉症：决策掉血，转化属性
        [10, "玉玉症", "每次决策损失{val1}%生命，每损失100生命提高1防御和1金币", 2, "hp_loss_pct", 3, 4, 5, "", 0, 0, 0, "", 0, 0, 0],
        # 11. 剑心通明：金币换暴击爆伤
        [11, "剑心通明", "金币减少{val1}%，获得{val2}%暴击率和暴击伤害，暴击永久+2攻", 2, "gold_reduce_pct", 10, 15, 20, "crit_stats_pct", 12, 15, 18, "", 0, 0, 0],
        # 12. 身残志坚：攻防减少，装备等级补偿
        [12, "身残志坚", "攻防减少{val1}%，武器等级每级+{val2}%攻击，护甲每级+{val3}%防御", 2, "stat_reduce_pct", 20, 30, 40, "weapon_bonus_pct", 1, 1.5, 2, "armor_bonus_pct", 1, 1.5, 2],
    ]
    
    # 写入数据
    for row_idx, talent in enumerate(talents, 2):
        for col_idx, value in enumerate(talent, 1):
            cell = ws.cell(row=row_idx, column=col_idx, value=value)
            cell.alignment = Alignment(horizontal="left" if col_idx in [2, 3] else "center")
    
    # 保存
    wb.save(EXCEL_PATH)
    print(f"[OK] 已添加天赋配置sheet，包含{len(talents)}个天赋，每个有白/蓝/金三种品质")

if __name__ == "__main__":
    add_talent_sheet()
