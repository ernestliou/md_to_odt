#!/usr/bin/env bash
# ==============================================================================
#  md_to_odt Toolkit - Automated Build & Formatting Pipeline
#  Copyright (c) 2026 Ernest Liou. All Rights Reserved.
#  Co-created by Ernest Liou & AI Assistant (Google DeepMind Antigravity)
#  Licensed under the MIT License.
# ==============================================================================

show_help() {
    echo "Markdown 轉 DOCX / ODT 自動化編譯與排版系統 (run_md_to_odt.sh)"
    echo ""
    echo "使用方式 (Usage):"
    echo "  ./md_to_odt/shell/run_md_to_odt.sh [TARGET_DIR] [MODE] [選項...]"
    echo "  或加入 PATH 後直接執行: md_to_odt [TARGET_DIR] [MODE] [選項...]"
    echo ""
    echo "位置參數 (Positional Arguments):"
    echo "  TARGET_DIR       指定欲掃描與轉檔的 Markdown 檔案目錄 (預設: 當前工作目錄)"
    echo "  MODE             換行解析模式:"
    echo "                     both | all - 混合模式 (硬換行 + 東亞折行) [預設]"
    echo "                     hard       - 硬換行模式 (markdown+hard_line_breaks)"
    echo "                     ea | east_asian - 東亞字元折行優化模式 (markdown+east_asian_line_breaks)"
    echo "                     std | standard  - 標準 Markdown 模式 (markdown)"
    echo ""
    echo "選項 (Options):"
    echo "  -h, --help       顯示此說明訊息並結束"
    echo "  --docx, -docx    轉檔為 Microsoft Word (.docx) 格式 (預設)"
    echo "  --odt, -odt      轉檔為 OpenDocument Text (.odt) 格式"
    echo "  -f, --force      強制轉換模式 (包含 AGENTS.md 並且清理舊圖檔)"
    echo "  --toc, -toc      顯式啟用目錄生成 (Table of Contents)"
    echo "  --no-toc         顯式停用目錄生成 (預設)"
    echo "  --toc-depth=N    指定目錄生成的層級深度 (預設: 3)"
    echo ""
    echo "範例 (Examples):"
    echo "  ./md_to_odt/shell/run_md_to_odt.sh . hard"
    echo "  ./md_to_odt/shell/run_md_to_odt.sh proposals hard --toc"
    echo "  ./md_to_odt/shell/run_md_to_odt.sh . hard --odt"
    echo "  ./md_to_odt/shell/run_md_to_odt.sh . hard --force"
}

# 優先檢查說明選單 (--help / -h)，避免無謂的軟體環境檢查
for arg in "$@"; do
    if [ "$arg" = "--help" ] || [ "$arg" = "-h" ]; then
        show_help
        exit 0
    fi
done

echo "[INFO] 正在檢查必要軟體與套件環境..."

# 1. 檢查並自動安裝 Python 3
if ! command -v python3 &> /dev/null; then
    echo "[WARN] python3 未安裝，正在透過 apt 進行安裝..."
    sudo apt update && sudo apt install python3 python3-pip -y
else
    echo "[INFO] 已偵測到 $(python3 --version)"
fi

# 2. 檢查並自動安裝 Node.js & npm
if ! command -v node &> /dev/null || ! command -v npm &> /dev/null; then
    echo "[WARN] nodejs/npm 未安裝，正在透過 apt 進行安裝..."
    sudo apt update && sudo apt install nodejs npm -y
else
    echo "[INFO] 已偵測到 node $(node --version), npm v$(npm --version)"
fi

# 3. 檢查並自動安裝 Pandoc
if ! command -v pandoc &> /dev/null; then
    echo "[WARN] pandoc 未安裝，正在透過 apt 進行安裝..."
    sudo apt update && sudo apt install pandoc -y
else
    echo "[INFO] 已偵測到 $(pandoc --version | head -n 1)"
fi

# 4. 檢查並自動安裝 Chromium
if ! command -v chromium &> /dev/null && [ ! -f /usr/bin/chromium ] && ! command -v chromium-browser &> /dev/null; then
    echo "[WARN] chromium 未安裝，正在進行 APT 安裝..."
    sudo apt update && (sudo apt install chromium-browser -y || sudo apt install chromium -y)
else
    echo "[INFO] 已確認 Chromium 瀏覽器環境。"
fi

# 設定 Puppeteer 的 Chromium 執行檔路徑與 Mermaid 圖檔高畫質參數 (避免 ODT/DOCX 嵌入圖片模糊)
export PUPPETEER_EXECUTABLE_PATH="${PUPPETEER_EXECUTABLE_PATH:-/usr/bin/chromium}"
if [ ! -f "$PUPPETEER_EXECUTABLE_PATH" ] && command -v chromium-browser &> /dev/null; then
    export PUPPETEER_EXECUTABLE_PATH="$(which chromium-browser)"
fi

# 5. 檢查與自動全域安裝 npm 套件 @mermaid-js/mermaid-cli
if ! command -v mmdc &> /dev/null; then
    echo "[INFO] @mermaid-js/mermaid-cli 未安裝，正在進行全局安裝..."
    sudo npm install -g @mermaid-js/mermaid-cli
else
    echo "[INFO] 已確認全域套件 @mermaid-js/mermaid-cli。"
fi

# 6. 檢查與自動全域安裝 npm 套件 mermaid-filter
if ! command -v mermaid-filter &> /dev/null; then
    echo "[INFO] mermaid-filter 未安裝，正在進行全局安裝..."
    sudo npm install -g mermaid-filter
else
    echo "[INFO] 已確認全域套件 mermaid-filter。"
fi

export MERMAID_FILTER_SCALE="${MERMAID_FILTER_SCALE:-3}"
export MERMAID_FILTER_WIDTH="${MERMAID_FILTER_WIDTH:-650}"
export MERMAID_FILTER_FORMAT="${MERMAID_FILTER_FORMAT:-png}"

echo "[INFO] 高畫質圖片設定: SCALE=$MERMAID_FILTER_SCALE, WIDTH=$MERMAID_FILTER_WIDTH, FORMAT=$MERMAID_FILTER_FORMAT"

# 2. 解析命令列參數 (--docx / -docx, --odt / -odt, --force / -f, --toc, --no-toc, --toc-depth=N, TARGET_DIR, MODE, --help / -h)
OUTPUT_FORMAT="docx"
FORCE_CONVERT=false
ENABLE_TOC=false
TOC_DEPTH=3
TARGET_DIR=""
MODE=""

for arg in "$@"; do
    case "$arg" in
        --help|-h)
            show_help
            exit 0
            ;;
        --docx|-docx)
            OUTPUT_FORMAT="docx"
            ;;
        --odt|-odt)
            OUTPUT_FORMAT="odt"
            ;;
        --force|-f)
            FORCE_CONVERT=true
            ;;
        --toc|-toc)
            ENABLE_TOC=true
            ;;
        --no-toc)
            ENABLE_TOC=false
            ;;
        --toc-depth=*)
            ENABLE_TOC=true
            TOC_DEPTH="${arg#*=}"
            ;;
        *)
            if [ -z "$TARGET_DIR" ]; then
                TARGET_DIR="$arg"
            elif [ -z "$MODE" ]; then
                MODE="$arg"
            fi
            ;;
    esac
done

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
SCRIPTS_DIR="$ROOT_DIR/scripts"
REFDOC_DIR="$ROOT_DIR/refdoc"
LOGS_DIR="$ROOT_DIR/logs"
PNGS_DIR="$ROOT_DIR/pngs"
mkdir -p "$LOGS_DIR"

TARGET_DIR="${TARGET_DIR:-$PWD}"
MODE="${MODE:-both}"

export MERMAID_FILTER_WIDTH="${MERMAID_FILTER_WIDTH:-950}"
export MERMAID_FILTER_SCALE="${MERMAID_FILTER_SCALE:-3}"
export MERMAID_FILTER_FORMAT="${MERMAID_FILTER_FORMAT:-png}"
echo "[INFO] 高畫質圖片設定: SCALE=$MERMAID_FILTER_SCALE, WIDTH=$MERMAID_FILTER_WIDTH, FORMAT=$MERMAID_FILTER_FORMAT"

case "$MODE" in
    std|standard)
        PANDOC_FORMAT="markdown"
        echo "[INFO] 使用標準 Markdown 模式 (markdown)"
        ;;
    hard)
        PANDOC_FORMAT="markdown+hard_line_breaks"
        echo "[INFO] 使用硬換行模式 (markdown+hard_line_breaks)"
        ;;
    ea|east_asian)
        PANDOC_FORMAT="markdown+east_asian_line_breaks"
        echo "[INFO] 使用東亞字元折行優化模式 (markdown+east_asian_line_breaks)"
        ;;
    both|all|*)
        PANDOC_FORMAT="markdown+hard_line_breaks+east_asian_line_breaks"
        echo "[INFO] 使用混合模式 (markdown+hard_line_breaks+east_asian_line_breaks)"
        ;;
esac

if [ "$FORCE_CONVERT" = true ]; then
    echo "[INFO] 強制轉換模式開啟 (--force)"
fi

echo "[INFO] 開始搜尋目錄 '$TARGET_DIR' 下的 .md 檔案並轉換為 .$OUTPUT_FORMAT..."

# 僅搜尋目標目錄下的第一層 .md 檔案（非遞迴），排除隱藏檔案
mapfile -t md_files < <(find "$TARGET_DIR" -maxdepth 1 -type f -name "*.md" -not -path '*/.*')

if [ ${#md_files[@]} -eq 0 ]; then
    echo "[WARN] 在 '$TARGET_DIR' 目錄下未找到任何 .md 檔案。"
    exit 0
fi

for f in "${md_files[@]}"; do
    filename="$(basename "$f")"
    doc_name="${filename%.md}"
    
    # 預設跳過 AGENTS.md 與 GEMINI.md，除非傳入 --force / -f
    if [ "$FORCE_CONVERT" = false ]; then
        shopt -s nocasematch
        if [[ "$filename" == "AGENTS.md" || "$filename" == "GEMINI.md" ]]; then
            echo "[INFO] 跳過 '$f' 轉換 (若需轉換請加入 --force 或 -f 參數)。"
            shopt -u nocasematch
            continue
        fi
        shopt -u nocasematch
    fi

    output_file="${f%.md}.${OUTPUT_FORMAT}"
    png_dir="$PNGS_DIR/$doc_name"
    mkdir -p "$png_dir"

    ref_doc_arg=""
    if [ -f "$REFDOC_DIR/custom_reference.${OUTPUT_FORMAT}" ]; then
        ref_doc_arg="--reference-doc=$REFDOC_DIR/custom_reference.${OUTPUT_FORMAT}"
        echo "[INFO] 已檢測到 custom_reference.${OUTPUT_FORMAT}，自動啟用自訂樣式範本。"
    else
        echo "[INFO] 未檢測到 custom_reference.${OUTPUT_FORMAT}，將使用系統預設範本。"
    fi

    toc_arg=""
    if [ "$ENABLE_TOC" = true ]; then
        toc_arg="--toc --toc-depth=$TOC_DEPTH"
        echo "[INFO] 已啟用目錄生成 (層級: $TOC_DEPTH)。"
    fi

    echo "[BUILD] 正在轉換: '$f' -> '$output_file' (圖檔保存至: '$png_dir')..."
    MERMAID_FILTER_LOC="$png_dir" PUPPETEER_EXECUTABLE_PATH="$PUPPETEER_EXECUTABLE_PATH" pandoc "$f" $ref_doc_arg $toc_arg -F mermaid-filter -f "$PANDOC_FORMAT" -t "$OUTPUT_FORMAT" --webtex -o "$output_file"
    
    # 將 mermaid-filter 產出的日誌檔按主檔名重新命名 (${doc_name}_mmf.err) 並移至 logs/ 目錄
    if [ -f "mermaid-filter.err" ]; then
        mv "mermaid-filter.err" "$LOGS_DIR/${doc_name}_mmf.err"
    fi
    if [ -f "$TARGET_DIR/mermaid-filter.err" ]; then
        mv "$TARGET_DIR/mermaid-filter.err" "$LOGS_DIR/${doc_name}_mmf.err"
    fi

    if command -v python3 &> /dev/null; then
        echo "[BUILD] 正在整理圖檔編號..."
        python3 "$SCRIPTS_DIR/organize_pngs.py" "$png_dir"
        if [ "$OUTPUT_FORMAT" = "odt" ]; then
            echo "[BUILD] 正在修正圖片尺寸以符合頁面邊界..."
            python3 "$SCRIPTS_DIR/patch_odt_image_size.py" "$output_file"
            echo "[BUILD] 正在修正公式字型為 Cambria Math..."
            python3 "$SCRIPTS_DIR/patch_odt_math_fonts.py" "$output_file"
            echo "[BUILD] 正在執行 MathML 符號相容性修正..."
            python3 "$SCRIPTS_DIR/patch_odt_mathml.py" "$output_file"
        fi
    else
        if [ "$OUTPUT_FORMAT" = "odt" ]; then
            echo "[WARN] 系統未安裝 python3，跳過圖檔整理、圖片尺寸縮放、公式字型與 MathML 修正。"
        else
            echo "[WARN] 系統未安裝 python3，跳過圖檔整理。"
        fi
    fi
done

echo "[SUCCESS] 所有 .md 檔案皆已成功轉換為 .$OUTPUT_FORMAT 檔案！"
