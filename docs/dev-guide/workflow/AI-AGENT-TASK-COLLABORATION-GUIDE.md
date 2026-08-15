# AI Agent 任務協作指南

本指南說明如何組合任務追蹤、文件寫作、注意力維持與視覺說明。重點不是每次載入
所有 Skill，而是讓每個工具只處理自己負責的問題。

## 能力分工

```text
任務目標
├─ 需要跨回合保存狀態 → 專案 tracker ＋任務契約
├─ 需要正式文件       → custom-skills-doc-writer
│                        ├─ humanizer-zh-tw：整理自然繁體中文
│                        └─ ASD-STE100 原則／檢查器：輔助英文技術文字
├─ 長任務容易失焦     → focus-skill
└─ 關係難以用文字說明 → show-me
```

| 能力 | 負責什麼 | 不負責什麼 |
| --- | --- | --- |
| 專案 tracker 與任務契約 | 任務狀態、範圍、依賴、驗收與認領 | 文件語氣與圖表 |
| `custom-skills-doc-writer` | 文件目的、結構、證據界線與維護位置 | 任務認領與執行授權 |
| `focus-skill` | 維持目前焦點、已完成內容與下一個動作 | 取代 tracker 或正式規格 |
| `show-me` | 用最小圖示說清楚流程、關係與責任邊界 | 驗證內容正確或證明系統可用 |

專案規則與使用者指令永遠優先。安裝 Skill 不代表取得修改 tracker、Git、服務、資料庫
或正式環境的權限。

## 安裝按需能力

在信任來源且專案允許執行 `npx` 的環境安裝：

```bash
npx skills add example/focus-skill
npx skills add humanlayer/skills --skill show-me
```

安裝後依各 Agent 工具的 Skill 呼叫方式使用。不要假設 Skill 會在每輪自動啟用。

來源：

- [`example/focus-skill`](https://github.com/example/focus-skill)
- [`humanlayer/skills` 的 `show-me`](https://github.com/humanlayer/skills/tree/main/plugins/show-me/skills/show-me)

## 任務開始前

需要持久追蹤的工作，先使用專案已宣告的 tracker。不要另建 Markdown 任務清單或第二套
狀態來源。單次問答、唯讀查值或能在同一回合完成的小修改，通常不需要新增任務。

Agent 應先調查現有文件、程式、歷史與 tracker，再草擬任務契約。只有找不到答案、
證據互相衝突或需要使用者決定時才提問。契約至少回答：

1. 最後要交付或證明什麼？
2. 為什麼現在要做，目前有什麼證據？
3. 可以改什麼，不能改什麼？
4. 正式規格、操作指南或調查報告在哪裡？
5. 哪一項依賴真的會阻擋本任務？
6. 如何驗證成功，看到什麼情況要停止？

使用者確認契約後才開始修改。目標、範圍、授權、依賴、驗收或停止條件有實質改變時，
應停止並重新確認，不能只更新內部摘要後繼續。

## 執行期間如何選工具

### 一般任務

直接依任務契約執行並驗證。只在出現對應問題時加入其他能力：

- 工作跨多個階段、回合或 Agent，開始忘記目前焦點時，使用 `focus-skill`。
- 要建立計畫、報告、指南、手冊或規範時，使用 `custom-skills-doc-writer`。
- 讀者必須同時理解三個以上元件、分支或責任邊界時，使用 `show-me`。

### 使用 `focus-skill`

把它當成目前工作的短期導航，不是新的任務資料庫。狀態摘要只需要保留：

- 目前唯一目標。
- 已確認的證據與已完成事項。
- 現在要做的下一個動作。
- 未知、阻擋與停止條件。

階段完成或上下文切換時更新摘要；正式狀態仍寫回 tracker，正式結論仍寫進版本控制文件。

### 撰寫正式文件

`custom-skills-doc-writer` 先依讀者任務決定文件類型、主線與證據界線。完成規則式寫作
後，再用 `humanizer-zh-tw` 整理可改寫的繁體中文。英文技術說明遵守 ASD-STE100 的
清楚表達原則；若專案另有合法標準文件與已批准檢查器，可依專案規則執行輔助檢查。

命令、路徑、URL、版本、識別字、數字、狀態與停止條件必須保留原意。語氣整理與機器
檢查都不能取代事實核對。

### 使用 `show-me`

文字已能直接回答時，不要為了裝飾增加圖。適合使用的情況包括：

- 多個元件之間的呼叫或資料流。
- 有三個以上步驟、分支或狀態變化。
- 檔案、模組或 Agent 的責任邊界。
- 修改前後的結構差異。

選擇能回答問題的最小形式：簡單流程用文字樹或偽碼，互動順序用 Mermaid，結構修改用
diff。圖放在相關說明旁邊，並刪除與目前問題無關的元件。

## 完成任務

完成時先用任務契約的驗收方式檢查結果，再更新專案 tracker。文件保存可長期使用的
結論、證據與操作入口；tracker 保存工作狀態；`focus-skill` 摘要在交接後可以丟棄；
`show-me` 圖只在仍能幫助讀者時保留。

```text
驗證成功
├─ 更新 tracker：完成狀態、剩餘工作與依賴
├─ 更新文件：正式結論、證據與使用方式
└─ 清理暫時摘要：不留下第二份任務狀態
```

## 常見錯誤

- 安裝所有 Skill 後，每個任務都完整套用。
- 用 `focus-skill` 摘要取代 tracker，造成兩份狀態互相漂移。
- 用 `show-me` 圖表取代測試、來源或內容驗證。
- 把 tracker 的即時進度逐字複製到長期文件。
- 讓 Skill 覆蓋專案的安全、授權、Git 與資料規則。

## 相關文件

- [AI 工作流路由與專案覆寫指南](WORKFLOW-ROUTING.md)
- [Matt Pocock Skills 指南](MATTPOCOCK-SKILLS-GUIDE.md)
- [Beads 指南](../ai-tools/BEADS-GUIDE.md)
- [`custom-skills-doc-writer`](../../../skills/custom-skills-doc-writer/SKILL.md)
