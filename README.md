# Markdown 轉 DOCX / ODT 自動化編譯與排版系統 (md_to_odt)

本目錄包含 **Markdown 轉 Microsoft Word (.docx) / OpenDocument Text (.odt) 自動化編譯、高畫質圖表渲染、圖片自動頁邊界 Fit 縮放、Cambria Math 數學公式修復與 MathML 相容性補釘工具組**。

---

## 📌 1. 系統特色 (System Features)

1. **軟體與套件自動檢測／安裝**：
   - 執行時自動檢查系統軟體與套件（Python 3.14.*、Node.js/npm、Pandoc、Chromium / Chrome、`@mermaid-js/mermaid-cli`、`mermaid-filter`）。
   - 若發現環境缺漏，會透過 Windows `winget` 或 Linux `apt` / `npm` 無縫完成自動安裝。
2. **多格式輸出支援 (.docx / .odt)**：
   - **預設轉為 Microsoft Word (`.docx`) 格式**。傳入 `--odt` 或 `-odt` 即可切換為 OpenDocument Text (`.odt`) 格式。
3. **ODT 超寬圖片自動縮放 Fit 頁面** (ODT 專屬補釘)：
   - 自動解析 `.odt` 內的 `<draw:frame>` 標籤，凡圖片物理寬度超過 A4 標準列印內文邊界（`15.52 cm` / `440 pt`），即自動將寬高等比例縮放至完美符合頁面邊界。
4. **條件式目錄生成 (Conditional Table of Contents)**：
   - 預設不插入目錄頁（保持正文簡潔）。僅在命令列明確傳入 `--toc` 或 `--toc-depth=N` 時才自動生成目錄結構。
5. **Cambria Math 數學公式字型對齊** (ODT 專屬補釘)：
   - 自動解開 `.odt` 壓縮檔，將所有內嵌方程式 (`Formula-*/settings.xml`) 之字型統一修復為標準學術數學字型 `Cambria Math`。
6. **LibreOffice MathML 相容性修復 (零倒問號 `¿`)** (ODT 專屬補釘)：
   - 5 層式 XML MathML 相容性修正：自動移除不合規的 `<mspace>`、合併多欄 `<mtable>` 儲存格、修復上標 `*` 與獨立 `/` 運算子，以及校正 `mathvariant` 屬性，確保在 LibreOffice 中呈現無瑕疵排版。
7. **高解析度 Mermaid 流程圖渲染**：
   - 自動將 Mermaid 流程圖轉換為高畫質 PNG 向量級點陣圖（3x Scale, 650px 寬度），並進行檔名號碼整理。

---

## 🚀 2. 使用方法與指令 (Usage & Commands)

### 2.1 Windows (CMD / PowerShell)

```cmd
# 1. 編譯指定目錄下的 Markdown (*.md ➔ *.docx，預設轉 DOCX)
.\md_to_odt\shell\run_md_to_odt.bat . hard

# 2. 轉檔為 OpenDocument Text (.odt) 格式 (--odt 或 -odt)
.\md_to_odt\shell\run_md_to_odt.bat . hard --odt

# 3. 編譯 proposals 目錄下的研究計畫書 (proposals/*.md ➔ proposals/*.docx)
.\md_to_odt\shell\run_md_to_odt.bat proposals hard

# 4. 顯式生成目錄結構 (Table of Contents，預設層級 3)
.\md_to_odt\shell\run_md_to_odt.bat . hard --toc

# 5. 指定目錄生成層級 (例: 4 層目錄)
.\md_to_odt\shell\run_md_to_odt.bat . hard --toc-depth=4

# 6. 強制包含 AGENTS.md 進行轉檔 (--force)
.\md_to_odt\shell\run_md_to_odt.bat . hard --force

# 7. 顯示說明訊息 (--help / -h)
.\md_to_odt\shell\run_md_to_odt.bat --help

# 💡 若已執行 install/install.bat 將 shell/ 加入 PATH，可直接使用別名：
md_to_odt . hard
md_to_odt proposals hard --odt --toc
```

### 2.2 Linux (Bash)

```bash
# 1. 編譯當前目錄 Markdown (預設轉為 .docx)
./md_to_odt/shell/run_md_to_odt.sh . hard

# 2. 轉檔為 OpenDocument Text (.odt) 格式
./md_to_odt/shell/run_md_to_odt.sh . hard --odt

# 3. 編譯研究計畫書並自動生成目錄 (預設轉為 .docx)
./md_to_odt/shell/run_md_to_odt.sh proposals hard --toc --toc-depth=3

# 4. 強制包含 AGENTS.md 轉檔
./md_to_odt/shell/run_md_to_odt.sh . hard --force

# 5. 顯示說明訊息 (--help / -h)
./md_to_odt/shell/run_md_to_odt.sh -h

# 💡 若已執行 install/install.sh 將 shell/ 加入 PATH，可直接使用別名：
md_to_odt . hard
```

---

## 🛠️ 3. 命令列參數說明 (Command Line Options)

| 參數選項 | 說明 | 預設值 |
| :--- | :--- | :--- |
| `TARGET_DIR` | 指定欲掃描與轉檔的 Markdown 檔案目錄（如 `.` 或 `proposals`） | 當前工作目錄 |
| `MODE` | 換行解析模式：`hard` (硬換行 `markdown+hard_line_breaks`)、`ea` (東亞折行)、`std` (標準) | `both` (混合模式) |
| `--docx` / `-docx` | **轉檔為 Microsoft Word (.docx) 格式** | `true` (預設) |
| `--odt` / `-odt` | **轉檔為 OpenDocument Text (.odt) 格式** | `false` |
| `--toc` / `-toc` | **顯式啟用目錄生成** (Table of Contents) | `false` (停用) |
| `--toc-depth=N` | 指定目錄生成的層級深度（例：`--toc-depth=4`） | `3` |
| `--force` / `-f` | **強制轉換模式**：強制包含 `AGENTS.md` 轉檔並重新清理圖檔目錄 | `false` (預設跳過) |
| `--help` / `-h` | **顯示說明訊息**：顯示使用方式、位置參數、選項說明與範例並結束 | - |

---

## 📂 4. 工具目錄與檔案架構 (Directory Structure)

```
md_to_odt/
├── README.md               # 本使用手冊
├── AGENTS.md               # AI Agent 專案記憶與開發規範
├── LICENSE                 # MIT License 授權條款
├── .gitignore              # Git 忽略設定 (排除 logs/, pngs/, 編譯產物與暫存檔)
├── install/                # 全域 PATH 安裝與解除安裝工具組
│   ├── install.bat         # Windows 一鍵將 shell/ 加入 User PATH 腳本
│   ├── install.sh          # Linux / macOS 一鍵將 shell/ 加入 Profile 腳本
│   ├── uninstall.bat       # Windows 一鍵從 User PATH 移除腳本
│   └── uninstall.sh        # Linux / macOS 一鍵從 Profile 移除腳本
├── refdoc/                 # 排版樣式參考範本 (Pandoc reference doc)
│   ├── custom_reference.docx # DOCX 樣式與排版參考範本
│   └── custom_reference.odt  # ODT 樣式與排版參考範本
├── scripts/                # 後處理與補釘 Python / PowerShell 工具組
│   ├── organize_pngs.py    # Mermaid 產出 PNG 圖檔序號整理腳本
│   ├── patch_odt_image_size.py # ODT 圖片尺寸自動 Fit 頁寬縮放腳本
│   ├── patch_odt_math_fonts.py # Cambria Math 公式字型修正腳本 (Python 版)
│   ├── patch_odt_math_fonts.ps1# Cambria Math 公式字型修正腳本 (PowerShell 備用版)
│   └── patch_odt_mathml.py # MathML 相容性與 LibreOffice 倒問號修復腳本
├── shell/                  # 轉檔核心腳本與捷徑別名
│   ├── md_to_odt           # Linux / macOS 命令列快速捷徑別名
│   ├── md_to_odt.bat       # Windows 命令列快速捷徑別名
│   ├── run_md_to_odt.bat   # Windows 轉檔與依賴自動檢測批次檔
│   └── run_md_to_odt.sh    # Linux Bash 轉檔與依賴自動檢測腳本
├── pngs/                   # Mermaid 轉出之高解析度 PNG 圖檔儲存目錄 (動態建立，不進版控)
└── logs/                   # 轉檔與 Mermaid 濾鏡錯誤日誌目錄 (動態建立，不進版控)
```

---

## 💡 5. 常見問題與除錯 (Troubleshooting)

1. **問：轉檔後公式出現紅色的倒問號 `¿`？**
   - **答**：這是 LibreOffice 無法解析某些特殊 MathML 標籤（如 `<mspace>` 或多欄 `<mtable>`）所引發。`shell/run_md_to_odt.bat` / `shell/run_md_to_odt.sh` 在產出 `.odt` 時已內建自動執行 `scripts/patch_odt_mathml.py`，會自動修復所有不符合 LibreOffice 規範的 MathML 結構。
2. **問：公式字型不是預設的 Cambria Math？**
   - **答**：轉檔腳本會在 Pandoc 產出 `.odt` 後，自動執行 `scripts/patch_odt_math_fonts.py`，將所有 `Formula-*/settings.xml` 中的字型更新為 `Cambria Math`。
3. **問：如何修改轉檔後的章節標題樣式或頁緣距離？**
   - **答**：若轉檔為 ODT，可直接使用 LibreOffice Writer 打開 `refdoc/custom_reference.odt` 修改樣式；若需套用 DOCX 樣式，可編輯 `refdoc/custom_reference.docx`，轉檔時會自動套用。

---

## 🌐 6. 全域與 PATH 設定指南 (Global PATH Setup Guide)

您可以將整份 `md_to_odt` 工具目錄移至系統中央位置（如 `~/tools/md_to_odt` 或 `C:\tools\md_to_odt`），並使用內建的一鍵腳本或手動設定系統 `PATH`，即可在任意工作目錄下快速對 Markdown 檔進行轉檔。

### ⚡ 方式一：使用一鍵安裝／解除安裝腳本 (推薦)

#### Linux / macOS
- **自動加入 PATH**：
  ```bash
  ./md_to_odt/install/install.sh
  source ~/.bashrc  # 或 source ~/.zshrc
  ```
- **自動從 PATH 移除**：
  ```bash
  ./md_to_odt/install/uninstall.sh
  ```

#### Windows (CMD / PowerShell)
- **自動加入 User PATH**：
  雙擊執行或在 CMD 中執行 `.\md_to_odt\install\install.bat`
- **自動從 User PATH 移除**：
  雙擊執行或在 CMD 中執行 `.\md_to_odt\install\uninstall.bat`

---

### 🛠️ 方式二：手動設定 PATH

#### Linux / macOS
1. **移動目錄並授權**：
   ```bash
   mkdir -p ~/tools && mv md_to_odt ~/tools/
   chmod +x ~/tools/md_to_odt/shell/run_md_to_odt.sh ~/tools/md_to_odt/shell/md_to_odt
   ```
2. **手動寫入 Profile**（在 `~/.bashrc` 或 `~/.zshrc` 底部加入）：
   ```bash
   export PATH="$HOME/tools/md_to_odt/shell:$PATH"
   ```

#### Windows (CMD / PowerShell)
1. 將 `md_to_odt` 移動至固定路徑（如 `C:\tools\md_to_odt`）。
2. 在「系統屬性 $\rightarrow$ 環境變數」中，將 `C:\tools\md_to_odt\shell` 加入使用者 `Path` 變數。

---

## 📜 7. 版權與創作者宣告 (Copyright & Authorship)

- **專案名稱**：`md_to_odt` (Markdown 自動化轉檔與排版工具組)
- **著作權人 (Copyright)**：© 2026 Ernest Liou. All Rights Reserved.
- **人機協同工程聲明 (Human-AI Co-Creation Notice)**：
  本工具套件由 **Ernest Liou** 完成總體需求規劃、工程架構設計與臨床驗證，並與 **AI Assistant (Google DeepMind Antigravity / Gemini)** 共同思考、演算法調教、跨平台腳本編寫與 OpenDocument XML/MathML 補釘開發（Human-AI Collaborative Engineering）。
- **授權條款 (License)**：[MIT License](./LICENSE)
