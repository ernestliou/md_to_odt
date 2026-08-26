#!/usr/bin/env bash
# ==============================================================================
#  md_to_odt Toolkit - PATH Uninstaller Script
#  Copyright (c) 2026 Ernest Liou. All Rights Reserved.
#  Co-created by Ernest Liou & AI Assistant (Google DeepMind Antigravity)
# ==============================================================================
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SHELL_DIR="$(cd "$SCRIPT_DIR/../shell" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

remove_from_profile() {
    local profile="$1"
    if [ -f "$profile" ]; then
        if grep -qE "(md_to_odt|# Added by md_to_odt installer)" "$profile"; then
            sed -i '/# Added by md_to_odt installer/d' "$profile" 2>/dev/null || true
            sed -i '/export PATH=.*md_to_odt.*/d' "$profile" 2>/dev/null || true
            echo "[SUCCESS] 已從 $profile 移除所有 md_to_odt 的 PATH 設定。"
        else
            echo "[INFO] $profile 中未找到 md_to_odt 的 PATH 設定。"
        fi
    fi
}

remove_from_profile "$HOME/.bashrc"
remove_from_profile "$HOME/.zshrc"

echo "[SUCCESS] 解除安裝完成！請重新開啟終端機，或執行 'source ~/.bashrc' 使變更生效。"
