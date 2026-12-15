# WowDict

[English](README.md) · [简体中文](README.zh-CN.md) · [繁體中文](README.zh-TW.md) · **한국어** · [Deutsch](README.de.md) · [Français](README.fr.md) · [Español](README.es.md) · [Italiano](README.it.md) · [Português](README.pt-BR.md) · [Русский](README.ru.md)

월드 오브 워크래프트용 마우스 오버 번역기입니다. **Alt** 키를 누른 채 게임 화면의 단어에 마우스를 올리면 번역이 표시됩니다. 예전 PC용 "화면 단어 검색" 사전처럼 동작하며, 와우의 11개 클라이언트 언어 사이를 모두 지원합니다. 사전은 플러그인 팩으로 제공됩니다.

하나의 패키지로 현재 모든 클라이언트에서 동작합니다: 본섭, WoW Forever(게임패드 UI 포함), 클래식 / 기념 서버, 클래식 진행 서버.

## 기능

- 툴팁, 퀘스트와 대화 텍스트, 채팅, 이름표 등 UI 전체에서 마우스 아래 단어를 번역합니다. 띄어쓰기가 없는 중국어는 커서 아래 글자를 중심으로 단어를 나눕니다.
- **와우 고유 명칭**: 아이템, 주문, NPC, 지역, 진영의 공식 명칭을 게임 데이터에서 가져와 모든 클라이언트 언어로 보여 줍니다(예: Stormwind City → 스톰윈드 / 暴风城 / Sturmwind). 와우에만 있는 단어는 이 명칭들에서 학습하고(Nightsaber → 夜刃豹) 와우 조어로 표시합니다.
- **와우 은어**: 직접 정리한 각 언어별 플레이어 은어 사전입니다. 역할, 풀링, 전리품 규칙, 쩔, 골팟, PvP 등을 다룹니다(예: boost → 쩔 / 代练 / буст, pug → 공팟 / 野团 / рандом).
- **사전 창**(미니맵 버튼 또는 `/wd`): 입력하는 동안 후보 단어를 보여 주고, 옆에 전체 뜻을 표시하며, 번역 언어에서 게임 언어로 역검색도 됩니다.
- **툴팁 패널**: 툴팁 옆에 그 안의 와우 명칭과 와우 전용 단어를 나열해, 하나하나 마우스를 올릴 필요가 없습니다. 게임패드에서도 동작합니다.
- 구("look forward to")와 전체 명칭("Thunder Bluff")을 단어보다 먼저 찾고, 활용형을 원형으로 바꾸며(wolves → wolf, went → go), 알려진 두 단어가 붙은 낯선 단어는 나눕니다(Thistlefur → thistle + fur).
- 난이도: 단어에 등급(1 = 가장 흔함, 10 = 가장 드묾)을 매긴 사전은 설정에 슬라이더가 생기며, 내 수준보다 쉬운 단어를 숨길 수 있습니다.
- 각 사전은 설정에서 끌 수 있고, 끈 팩은 불러오지 않습니다.
- 인터페이스 언어는 번역 언어를 따르며 따로 지정할 수도 있습니다. 11개 클라이언트 언어 모두 번역되어 있고, 내장 글꼴이 모든 문자를 지원합니다.
- 읽기 전용, 오염(taint) 없음: 자체 팝업과 패널만 사용하며 블리자드 프레임이나 보안 프레임을 건드리지 않습니다. 와우가 요구하는 것 외에는 전역 변수를 만들지 않습니다.

## 사용법

| | |
|---|---|
| Alt + 마우스 올리기 | 커서 아래 단어의 번역 표시 |
| `/wd [단어]` | 사전 창 열기(단어 검색) |

나머지 설정(검색 키, 텍스트 범위, 툴팁 패널, 언어, 사전과 난이도, 미니맵 버튼)은 설정 창에 있습니다. 사전 창의 톱니바퀴를 누르거나 미니맵 버튼을 오른쪽 클릭하세요.

툴팁은 마우스가 벗어나면 사라집니다. 천천히 읽으려면 **고정**을 단축키로 지정하세요(단축키 설정 → 애드온 → WowDict). 툴팁이 리더 창으로 복사되어 모든 단어에 마우스를 올릴 수 있습니다.

### 게임패드 (WoW Forever)

**고정**, **다음 단어**, **이전 단어**를 컨트롤러 버튼에 지정하세요(단축키 설정 → 애드온 → WowDict). 고정은 보이는 툴팁(또는 선택한 요소의 텍스트)을 리더로 복사하고, 다음/이전 단어로 단어를 하나씩 이동합니다.

## 언어와 사전

WowDict는 클라이언트에서 게임 언어를 읽고, 번역 언어는 설정에서 고릅니다(사전이 설치된 언어 중 선택). 해당 언어 쌍에 필요한 팩만 불러옵니다. WowDict와 언어 팩(CurseForge의 "WowDict: Any → <언어>")을 설치하면 설치된 언어가 자동으로 선택됩니다. 언어 팩이 없으면 하나를 설치할 때까지 단어 조회가 꺼져 있습니다.

| 팩 | 출처 | 라이선스 |
|---|---|---|
| `WowDict_ECDICT_enUS_zhCN`, `WowDict_ECDICT_Reverse_enUS_zhCN` | [ECDICT](https://github.com/skywind3000/ECDICT): 영어 ↔ 중국어, 난이도 포함 | MIT |
| `WowDict_CEDICT_zhCN_enUS`, `..._zhTW_enUS` | [CC-CEDICT](https://www.mdbg.net/chinese/dictionary?page=cc-cedict): 중국어 → 영어 | CC BY-SA 4.0 |
| `WowDict_HanDeDict_*` | [HanDeDict](https://github.com/zydeo/HanDeDict): 중국어 ↔ 독일어 | CC BY-SA |
| `WowDict_Wiktionary_<원문>_<번역>` | [위키낱말사전](https://www.wiktionary.org/)([kaikki.org](https://kaikki.org/) 경유): 각 언어 → 영어, 영어 → 각 언어, 그 밖의 쌍은 영어 번역표로 연결 | CC BY-SA |
| `WowDict_WoW_<언어>`, `WowDict_WoWNames_<언어>` | 모든 제품의 게임 데이터에서 가져온 공식 명칭, 11개 클라이언트 언어 | Blizzard Entertainment |
| `WowDict_Glossary` | 직접 정리한 와우 은어, 11개 클라이언트 언어 | MIT |

언어 쌍별 지원 현황, 팩 형식, 개발 정보는 [영어 README](README.md)를 참고하세요.

## 라이선스

MIT. 사전 데이터: ECDICT(MIT), CC-CEDICT·HanDeDict·위키낱말사전은 CC BY-SA이므로 이를 바탕으로 만든 팩도 CC BY-SA입니다. 와우 명칭은 Blizzard Entertainment의 게임 데이터입니다. 내장 글꼴은 Noto Sans SC / TC / KR 및 Noto Sans에서 파생되었으며 SIL Open Font License 1.1을 따릅니다.
