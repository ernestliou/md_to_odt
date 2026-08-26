# AGENTS.md - Markdown 轉 DOCX / ODT 自動化編譯與排版系統 (md_to_odt)

## 📌 1. 專案核心定位與架構總覽 (Project Mission & Architecture)

`md_to_odt` 是一套專為學術論文、技術報告、研究計畫書與規格文檔設計的 **Markdown 轉 Microsoft Word (`.docx`) / OpenDocument Text (`.odt`) 全自動化編譯、高畫質圖表渲染、頁邊界自動 Fit 縮放、Cambria Math 數學公式修復與 LibreOffice MathML 相容性補釘工具組**。

本系統具備**完全跨平台（Windows CMD/PowerShell 與 Linux/macOS Bash）**支援能力，並具備環境依賴自動偵測／無痛安裝、自訂排版範本套用、條件式目錄生成、以及 5 層式 MathML / OpenDocument XML 後處理補釘能力。

---

## 📂 2. 模組與檔案結構 (Project Structure)

```
md_to_odt/
├── README.md               # 專案說明文件與使用手冊
├── AGENTS.md               # AI Agent 專案記憶、架構規範與開發準則 (本文件)
├── LICENSE                 # MIT License 授權條款
├── .gitignore              # Git 忽略設定 (排除 logs/, pngs/, 編譯產物與暫存檔)
├── install/                # 全域 PATH 安裝與解除安裝工具組
│   ├── install.bat         # Windows 一鍵將 shell/ 加入 User PATH 腳本
│   ├── install.sh          # Linux / macOS 一鍵將 shell/ 加入 Profile 腳本
│   ├── uninstall.bat       # Windows 一鍵從 User PATH 移除腳本
│   └── uninstall.sh        # Linux / macOS 一鍵從 Profile 移除腳本
├── refdoc/                 # 排版與樣式範本 (Pandoc reference doc)
│   ├── custom_reference.docx # Word DOCX 排版與樣式範本
│   └── custom_reference.odt  # LibreOffice ODT 排版與樣式範本
├── scripts/                # 後處理與補釘 Python / PowerShell 工具組
│   ├── organize_pngs.py    # Mermaid 產出圖檔之自然排序與雙位數序號重命名腳本
│   ├── patch_odt_image_size.py # ODT 圖片寬度自動偵測與 A4 頁邊界等比例縮放腳本
│   ├── patch_odt_math_fonts.py # ODT 內嵌數學公式字型鎖定為 Cambria Math (Python 版)
│   ├── patch_odt_math_fonts.ps1# ODT 內嵌數學公式字型鎖定為 Cambria Math (PowerShell 備用版)
│   └── patch_odt_mathml.py # LibreOffice MathML 5 層式相容性修復 (消除倒問號 ¿ 錯誤)
├── shell/                  # 轉檔核心腳本與捷徑別名
│   ├── md_to_odt           # Linux / macOS 命令列快速捷徑別名
│   ├── md_to_odt.bat       # Windows 命令列快速捷徑別名
│   ├── run_md_to_odt.bat   # Windows 轉檔主腳本 (含依賴自動檢測與 Winget 安裝)
│   └── run_md_to_odt.sh    # Linux / macOS 轉檔主腳本 (含依賴自動檢測與 APT 安裝)
├── pngs/                   # Mermaid 轉出之高解析度圖檔目錄 (執行時動態建立，不進版控)
└── logs/                   # 編譯與 Mermaid 濾鏡日誌目錄 (*_mmf.err，執行時動態建立，不進版控)
```

---

## ⚙️ 3. 核心工具鏈與技術規格 (Technical Specifications)

### 3.1 系統依賴 (Dependencies)
* **Python**: 3.8+ (推薦 Python 3.14.*)
* **Pandoc**: 3.0+
* **Node.js & npm**: Node LTS
* **@mermaid-js/mermaid-cli (`mmdc`)**: 全域 npm 套件
* **mermaid-filter**: 全域 npm 套件（Pandoc Filter）
* **Chromium / Google Chrome**: 提供 Puppeteer 無頭渲染 Mermaid 向量圖

### 3.2 Mermaid 高畫質圖表渲染設定
* `MERMAID_FILTER_SCALE=3`：3 倍點陣解析度，防止 Word / LibreOffice 嵌入圖片模糊。
* `MERMAID_FILTER_WIDTH=650`：標準版面合適寬度（px）。
* `MERMAID_FILTER_FORMAT=png`：輸出無損 PNG 格式。
* 圖檔輸出目錄：`pngs/<doc_name>/`（排除於 Git 版控外）。

### 3.3 ODT 專屬後處理補釘機制 (Post-processing Patches)
1. **圖片自動縮放 (`scripts/patch_odt_image_size.py`)**：
   - 掃描 `content.xml` 內所有 `<draw:frame>` 且包含 `<draw:image>` 之節點。
   - 上限寬度：`440.0 pt`（約 `15.52 cm`，精確符合 A4 標準頁面版心寬度）。
   - 當圖片寬度超過上限時，以 `scale_ratio = max_width / current_width` 自動等比例縮小寬度與高度。
2. **Cambria Math 公式字型補釘 (`scripts/patch_odt_math_fonts.py` / `scripts/patch_odt_math_fonts.ps1`)**：
   - 解構 `.odt` 壓縮檔中所有 `Formula-*/settings.xml`。
   - 將 `FontNameVariables`, `FontNameFunctions`, `FontNameNumbers`, `FontNameText`, `FontNameSerif`, `FontNameSans`, `FontNameFixed` 全部統一設為 `Cambria Math`。
   - 設定 `BaseFontHeight=12`，`IsTextMode=false`。
3. **MathML 相容性與倒問號消除 (`scripts/patch_odt_mathml.py`)**：
   - **Stage 1 (移除 mspace)**：刪除 LibreOffice 不支援導致紅倒問號 `¿` 的 `<mspace>` 標籤。
   - **Stage 2 (合併 mtable 多欄)**：將多欄 `<mtable>` 的多個 `<mtd>` 合併為單一 `<mtd>`，避免多欄欄位分隔線引起之解析錯誤。
   - **Stage 3 (修復上標星號)**：將 `<msup>`/`<msubsup>` 中的 `<mo>*</mo>` 轉為 `<mtext>*</mtext>`。
   - **Stage 4 (修復獨立斜線)**：非 `<mfrac>` 內的獨立 `<mo>/</mo>` 轉為 `<mtext>/</mtext>`。
   - **Stage 5 (修復行首運算子)**：處於公式開頭的 `+`, `-`, `>`, `<`, `>=`, `<=` 轉為 `<mtext>`。
   - **Stage 6 (正規化 mathvariant)**：修正特殊數學字元（Script, Fraktur, Double-struck 等 Unicode 代碼點轉換為標準拉丁字元與 bold/italic 標籤）。

---

## 🛠️ 4. 參數規格與命令列介面 (CLI Specifications)

### 4.1 位置參數 (Positional Arguments)
1. `TARGET_DIR` (可選，預設: 當前工作目錄 `%CD%` / `$PWD`)：指定欲掃描與批次轉檔的 Markdown 目錄。
2. `MODE` (可選，預設: `both`)：換行解析模式：
   - `both` / `all`: 混合模式 (`markdown+hard_line_breaks+east_asian_line_breaks`)
   - `hard`: 硬換行模式 (`markdown+hard_line_breaks`)
   - `ea` / `east_asian`: 東亞字元折行優化模式 (`markdown+east_asian_line_breaks`)
   - `std` / `standard`: 標準 Markdown 模式 (`markdown`)

### 4.2 選項旗標 (Flags & Options)
* `--docx` / `-docx`：輸出 Microsoft Word 格式（預設）。
* `--odt` / `-odt`：輸出 OpenDocument Text 格式（會自動觸發 3 個 ODT 補釘工具）。
* `--toc` / `-toc`：顯式啟用目錄生成。
* `--no-toc`：顯式停用目錄生成（預設）。
* `--toc-depth=N`：指定目錄深度（預設: 3）。
* `--force` / `-f`：強制轉換模式（包含 `AGENTS.md` 轉檔，並重新清理圖檔目錄）。
* `--help` / `-h`：顯示使用方式與說明並退出。

---

## 📋 5. AI Agent 開發與維護準則 (Agent Guidelines)

1. **跨平台對等性 (Cross-Platform Parity)**：
   - 任何在 `shell/run_md_to_odt.bat` 中新增或修改的參數、環境偵測、流程邏輯，**必須**同步在 `shell/run_md_to_odt.sh` 中實現，反之亦然。
2. **AGENTS.md 排除原則**：
   - 預設批次轉檔時，必須維持自動跳過 `AGENTS.md` 與 `GEMINI.md` 的行為，只有在明確傳入 `--force` / `-f` 時才允許將其轉檔。
3. **ODT XML 結構安全性**：
   - 修改 `scripts/patch_odt_*.py` 腳本時，必須保留標準 XML 命名空間（`office`, `xlink`, `config`, `ooo`, `draw`, `svg`, `text`, `style` 等），不得破壞 OpenDocument 規範。
4. **路徑獨立性與便攜性**：
   - 所有腳本內部應使用動態相對路徑解析專案根目錄（如 Windows: `%~dp0..`、Linux: `$(dirname "${BASH_SOURCE[0]}")/..`），嚴禁寫死任何絕對使用者路徑。
5. **日誌與產物版控隔離**：
   - 產生的錯誤日誌統一歸檔至專案 `logs/` 目錄，Mermaid PNG 圖檔集中保存於 `pngs/` 目錄。
   - `logs/` 與 `pngs/` 目錄由 `.gitignore` 完全排除，嚴禁推入 Git 版控。
