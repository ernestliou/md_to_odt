#!/usr/bin/env bash
# ==============================================================================
#  md_to_odt Toolkit - PATH Installer Script
#  Copyright (c) 2026 Ernest Liou. All Rights Reserved.
#  Co-created by Ernest Liou & AI Assistant (Google DeepMind Antigravity)
# ==============================================================================
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SHELL_DIR="$(cd "$SCRIPT_DIR/../shell" && pwd)"
chmod +x "$SHELL_DIR/run_md_to_odt.sh" "$SHELL_DIR/md_to_odt" "$SCRIPT_DIR/install.sh" "$SCRIPT_DIR/uninstall.sh" 2>/dev/null || true

PATH_LINE="export PATH=\"$SHELL_DIR:\$PATH\""
COMMENT_MARK="# Added by md_to_odt installer"

add_to_profile() {
    local profile="$1"
    if [ -f "$profile" ]; then
        # 自動清理所有舊的 md_to_odt PATH 設定
        sed -i '/# Added by md_to_odt installer/d' "$profile" 2>/dev/null || true
        sed -i '/export PATH=.*md_to_odt.*/d' "$profile" 2>/dev/null || true
        
        echo "" >> "$profile"
        echo "$COMMENT_MARK" >> "$profile"
        echo "$PATH_LINE" >> "$profile"
        echo "[SUCCESS] 已將 md_to_odt (${SHELL_DIR}) 加入到 $profile"
    fi
}

add_to_profile "$HOME/.bashrc"
add_to_profile "$HOME/.zshrc"

echo "[SUCCESS] 安裝完成！請重新開啟終端機，或執行以下指令使 PATH 生效："
echo "  source ~/.bashrc  # 或 source ~/.zshrc"
