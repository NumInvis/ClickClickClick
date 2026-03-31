#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
刷新Excel公式缓存
"""

import os
from openpyxl import load_workbook

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
CONFIG_DIR = os.path.join(BASE_DIR, "..", "data", "config")
EXCEL_PATH = os.path.join(CONFIG_DIR, "game_data.xlsx")

def refresh_excel():
    """打开并保存Excel以刷新公式缓存"""
    if not os.path.exists(EXCEL_PATH):
        raise FileNotFoundError(f"找不到 game_data.xlsx：{EXCEL_PATH}")
    
    # 以普通模式打开（不是data_only模式）
    wb = load_workbook(EXCEL_PATH, data_only=False)
    
    # 保存以刷新缓存
    wb.save(EXCEL_PATH)
    print("[OK] Excel公式缓存已刷新")

if __name__ == "__main__":
    refresh_excel()
