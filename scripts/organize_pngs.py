#!/usr/bin/env python3
# ==============================================================================
#  md_to_odt Toolkit - Mermaid PNG Image Organization Utility
#  Copyright (c) 2026 Ernest Liou. All Rights Reserved.
#  Co-created by Ernest Liou & AI Assistant (Google DeepMind Antigravity)
#  Licensed under the MIT License.
# ==============================================================================

import os
import sys
import re

def organize_pngs(png_dir):
    if not os.path.exists(png_dir):
        print(f"[WARN] 找不到圖片目錄: {png_dir}")
        return

    png_files = [f for f in os.listdir(png_dir) if f.lower().endswith('.png')]
    if not png_files:
        print(f"[INFO] 目錄中無 PNG 檔案: {png_dir}")
        return

    # 按自然順序排序
    def sort_key(s):
        return [int(text) if text.isdigit() else text.lower() for texttext in [re.split(r'(\d+)', s)] for text in texttext]

    png_files.sort(key=sort_key)

    renamed_count = 0
    for idx, fname in enumerate(png_files, start=1):
        # 檢查檔名開頭是否已經帶有雙位數數字或帶字母後綴 (如 01a-, 05b- 等)
        if not re.match(r'^\d{2}[a-z]?-', fname):
            new_fname = f"{idx:02d}-{fname}"
            old_path = os.path.join(png_dir, fname)
            new_path = os.path.join(png_dir, new_fname)
            try:
                os.replace(old_path, new_path)
                print(f"[RENAMED] {fname} -> {new_fname}")
                renamed_count += 1
            except Exception as e:
                print(f"[ERROR] 重新命名 {fname} 失敗: {e}")

    print(f"[SUCCESS] 圖片目錄 {png_dir} 完成編號整理（重命名了 {renamed_count} 個圖檔）。")

if __name__ == '__main__':
    if len(sys.argv) > 1:
        target_dir = sys.argv[1]
        organize_pngs(target_dir)
    else:
        print("Usage: python organize_pngs.py <png_directory_path>")
