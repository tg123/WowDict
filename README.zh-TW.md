# WowDict

[English](README.md) · [简体中文](README.zh-CN.md) · **繁體中文** · [한국어](README.ko.md) · [Deutsch](README.de.md) · [Français](README.fr.md) · [Español](README.es.md) · [Italiano](README.it.md) · [Português](README.pt-BR.md) · [Русский](README.ru.md)

魔獸世界裡的螢幕取詞：按住 **Alt**，把滑鼠移到介面上的任意單字，就能看到它的翻譯，就像經典的螢幕取詞字典。支援魔獸世界全部 11 種用戶端語言之間互譯，字典以插件包形式提供。

一個插件包適用於所有現行用戶端：正式服、WoW Forever（包括搖桿介面）、經典舊世 / 週年服以及經典懷舊進度伺服器。

## 功能

- 取詞範圍：滑鼠提示、任務與對話文字、聊天、名條以及其他介面。中文沒有空格，會以滑鼠所指的字為中心自動斷詞。
- **WoW 名稱**：物品、法術、NPC、地區與陣營的官方名稱，來自遊戲本身的資料，涵蓋所有用戶端語言（如 Stormwind City → 暴風城 / Sturmwind / Ventormenta）。只在魔獸裡出現的詞會從這些名稱中學習（Nightsaber → 夜刃豹），並標示為「WoW 造詞」。
- **WoW 術語**：手工整理的各語言玩家俚語，包括職責、拉怪、分裝規則、代練、金團、PVP 等（如 boost → 代練 / 쩔 / буст，pug → 野團 / 공팟 / рандом）。
- **字典視窗**（小地圖按鈕或 `/wd`）：輸入時給出候選詞，右側顯示完整釋義，還能從翻譯語言反查遊戲語言。
- **滑鼠提示面板**：在滑鼠提示旁列出其中的 WoW 名稱與魔獸專有詞，不用逐一懸停；搖桿也能用。
- 先比對片語（look forward to）與完整名稱（Thunder Bluff），再比對單字；詞形會還原（wolves → wolf，went → go）；由兩個已知詞拼成的生詞會被拆開（Thistlefur → thistle + fur）。
- 難度分級：替單字標了等級的字典（1 = 最常見，10 = 最罕見）會在設定裡有一個滑桿，可以隱藏低於你程度的詞。
- 每個字典都可以在設定裡關閉，關閉後不會載入。
- 介面語言預設跟隨翻譯語言，也可以另外設定。已翻譯全部 11 種用戶端語言，內建字型涵蓋所有文字。
- 唯讀、不汙染（taint-free）：WowDict 使用自己的彈窗與面板，從不修改暴雪框架或安全框架，除 WoW 必需的之外不定義任何全域變數。

## 使用

| | |
|---|---|
| 按住 Alt + 懸停 | 顯示滑鼠下單字的翻譯 |
| `/wd [單字]` | 開啟字典視窗（並查詢該字） |

其他選項（取詞按鍵、取詞範圍、滑鼠提示面板、語言、字典與難度、小地圖按鈕）都在設定視窗裡：點字典視窗裡的齒輪，或右鍵點擊小地圖按鈕。

滑鼠離開時滑鼠提示會消失。想慢慢看的話，請綁定 **固定**（按鍵設定 → 插件 → WowDict）：它會把滑鼠提示複製到閱讀器裡，閱讀器裡的每個字都可以懸停取詞。

### 搖桿（WoW Forever）

把 **固定**、**下一個字**、**上一個字** 綁定到搖桿按鍵（按鍵設定 → 插件 → WowDict）：固定會把目前的滑鼠提示（或所選元素的文字）複製到閱讀器，下一個字 / 上一個字在其中逐字切換。

## 語言與字典

WowDict 從用戶端讀取遊戲語言，翻譯語言在設定裡選擇（可選任何已安裝字典的語言），只載入該語言組合需要的字典。安裝 WowDict 和一個語言包（CurseForge 上的「WowDict: Any → <語言>」），會自動選擇已安裝的語言；沒有語言包時取詞保持關閉，直到安裝語言包。

| 字典包 | 來源 | 授權 |
|---|---|---|
| `WowDict_ECDICT_enUS_zhCN`、`WowDict_ECDICT_Reverse_enUS_zhCN` | [ECDICT](https://github.com/skywind3000/ECDICT)：英 ↔ 中，含難度分級 | MIT |
| `WowDict_CEDICT_zhCN_enUS`、`..._zhTW_enUS` | [CC-CEDICT](https://www.mdbg.net/chinese/dictionary?page=cc-cedict)：中 → 英 | CC BY-SA 4.0 |
| `WowDict_HanDeDict_*` | [HanDeDict](https://github.com/zydeo/HanDeDict)：中 ↔ 德 | CC BY-SA |
| `WowDict_Wiktionary_<來源>_<目標>` | [維基詞典](https://www.wiktionary.org/)（經 [kaikki.org](https://kaikki.org/)）：各語言 → 英、英 → 各語言，其他語言組合透過英語翻譯表連接 | CC BY-SA |
| `WowDict_WoW_<語言>`、`WowDict_WoWNames_<語言>` | 各產品遊戲資料中的官方名稱，涵蓋全部 11 種用戶端語言 | 暴雪娛樂 |
| `WowDict_Glossary` | 手工整理的 WoW 術語，涵蓋全部 11 種用戶端語言 | MIT |

各語言組合的涵蓋情況、字典包格式與開發說明請見[英文 README](README.md)。

## 授權

MIT。字典資料：ECDICT（MIT）；CC-CEDICT、HanDeDict 與維基詞典為 CC BY-SA，由它們產生的字典包同樣為 CC BY-SA。WoW 名稱屬於暴雪娛樂的遊戲資料。內建字型衍生自 Noto Sans SC / TC / KR 與 Noto Sans，採用 SIL 開放字型授權 1.1。
