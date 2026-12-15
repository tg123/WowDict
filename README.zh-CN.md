# WowDict

[English](README.md) · **简体中文** · [繁體中文](README.zh-TW.md) · [한국어](README.ko.md) · [Deutsch](README.de.md) · [Français](README.fr.md) · [Español](README.es.md) · [Italiano](README.it.md) · [Português](README.pt-BR.md) · [Русский](README.ru.md)

魔兽世界里的屏幕取词：按住 **Alt**，把鼠标移到界面上的任意单词，就能看到它的翻译，就像当年的金山词霸。支持魔兽世界全部 11 种客户端语言之间互译，词典以插件包形式提供。

一个插件包适用于所有当前客户端：正式服、WoW Forever（包括手柄界面）、经典旧世 / 周年服以及经典怀旧进度服。

## 功能

- 取词范围：鼠标提示、任务和对话文本、聊天、姓名板以及其他界面。中文没有空格，会以鼠标所指的字为中心自动分词。
- **WoW 名称**：物品、法术、NPC、地区和阵营的官方名称，来自游戏自身数据，覆盖所有客户端语言（如 Stormwind City → 暴风城 / Sturmwind / Ventormenta）。只在魔兽里出现的词会从这些名称中学习（Nightsaber → 夜刃豹），并标注为“WoW 造词”。
- **WoW 黑话**：手工整理的各语言玩家俚语，包括职责、拉怪、分装规则、代练、金团、PVP 等（如 boost → 代练 / 쩔 / буст，pug → 野团 / 공팟 / рандом）。
- **词典窗口**（小地图按钮或 `/wd`）：输入时给出候选词，右侧显示完整释义，还能从翻译语言反查游戏语言。
- **鼠标提示面板**：在鼠标提示旁列出其中的 WoW 名称和魔兽专有词，不用逐个悬停；手柄也能用。
- 先匹配短语（look forward to）和完整名称（Thunder Bluff），再匹配单词；词形会还原（wolves → wolf，went → go）；由两个已知词拼成的生词会被拆开（Thistlefur → thistle + fur）。
- 难度分级：给单词标了等级的词典（1 = 最常见，10 = 最生僻）会在设置里有一个滑块，可以隐藏低于你水平的词。
- 每个词典都可以在设置里关闭，关闭后不会加载。
- 界面语言默认跟随翻译语言，也可以单独设置。已翻译全部 11 种客户端语言，自带字体覆盖所有文字。
- 只读、不污染（taint-free）：WowDict 使用自己的弹窗和面板，从不修改暴雪框体或安全框体，除 WoW 必需的之外不定义任何全局变量。

## 使用

| | |
|---|---|
| 按住 Alt + 悬停 | 显示鼠标下单词的翻译 |
| `/wd [单词]` | 打开词典窗口（并查询该词） |

其他选项（取词按键、取词范围、鼠标提示面板、语言、词典及难度、小地图按钮）都在设置窗口里：点词典窗口里的齿轮，或右键点击小地图按钮。

鼠标离开时鼠标提示会消失。想慢慢看的话，请绑定 **固定**（按键设置 → 插件 → WowDict）：它会把鼠标提示复制到阅读器里，阅读器里的每个词都可以悬停取词。

### 手柄（WoW Forever）

把 **固定**、**下一个词**、**上一个词** 绑定到手柄按键（按键设置 → 插件 → WowDict）：固定会把当前的鼠标提示（或所选元素的文字）复制到阅读器，下一个词 / 上一个词在其中逐词切换。

## 语言和词典

WowDict 从客户端读取游戏语言，翻译语言在设置里选择（可选任何已安装词典的语言），只加载该语言对需要的词典。安装 WowDict 和一个语言包（CurseForge 上的“WowDict: Any → <语言>”），会自动选择已安装的语言；没有语言包时取词保持关闭，直到安装语言包。

| 词典包 | 来源 | 许可 |
|---|---|---|
| `WowDict_ECDICT_enUS_zhCN`、`WowDict_ECDICT_Reverse_enUS_zhCN` | [ECDICT](https://github.com/skywind3000/ECDICT)：英 ↔ 汉，带难度分级 | MIT |
| `WowDict_CEDICT_zhCN_enUS`、`..._zhTW_enUS` | [CC-CEDICT](https://www.mdbg.net/chinese/dictionary?page=cc-cedict)：汉 → 英 | CC BY-SA 4.0 |
| `WowDict_HanDeDict_*` | [HanDeDict](https://github.com/zydeo/HanDeDict)：汉 ↔ 德 | CC BY-SA |
| `WowDict_Wiktionary_<源>_<目标>` | [维基词典](https://www.wiktionary.org/)（经 [kaikki.org](https://kaikki.org/)）：各语言 → 英、英 → 各语言，其他语言对通过英语翻译表连接 | CC BY-SA |
| `WowDict_WoW_<语言>`、`WowDict_WoWNames_<语言>` | 各产品游戏数据中的官方名称，覆盖全部 11 种客户端语言 | 暴雪娱乐 |
| `WowDict_Glossary` | 手工整理的 WoW 黑话，覆盖全部 11 种客户端语言 | MIT |

各语言对的覆盖情况、词典包格式和开发说明见[英文 README](README.md)。

## 许可

MIT。词典数据：ECDICT（MIT）；CC-CEDICT、HanDeDict 和维基词典为 CC BY-SA，由它们生成的词典包同样为 CC BY-SA。WoW 名称属于暴雪娱乐的游戏数据。自带字体派生自 Noto Sans SC / TC / KR 和 Noto Sans，采用 SIL 开放字体许可证 1.1。
