# WowDict

[English](README.md) · [简体中文](README.zh-CN.md) · [繁體中文](README.zh-TW.md) · [한국어](README.ko.md) · **日本語** · [Deutsch](README.de.md) · [Français](README.fr.md) · [Español](README.es.md) · [Italiano](README.it.md) · [Português](README.pt-BR.md) · [Русский](README.ru.md)

World of Warcraft のマウスオーバー翻訳アドオンです。**Alt** を押しながらゲーム画面の単語にカーソルを合わせると、その訳が表示されます。昔ながらの「画面上の単語を引く」辞書ソフトと同じ使い方です。WoW の 11 のクライアント言語どうしで翻訳でき、日本語にも翻訳できます。辞書はプラグインのパックとして提供されます。

1 つのパッケージで現行のすべてのクライアントに対応します：Retail、WoW Forever（ゲームパッド UI を含む）、Classic Era / Anniversary、Classic プログレッションサーバー。

## WoW と日本語について

WoW には日本語クライアントがないため、日本のプレイヤーの多くは英語クライアントでプレイしています。WowDict の日本語対応は次のとおりです。

- 日本語は**翻訳先の言語**と**表示言語**として使えます。ゲーム本文の言語にはなりません（ゲーム本文はクライアントの言語、たとえば英語のまま読み取ります）。
- 訳語は[ウィクショナリー](https://www.wiktionary.org/)（[kaikki.org](https://kaikki.org/) 経由）から作成しています。英語 → 日本語は英語版ウィクショナリーの翻訳表から、その他の言語 → 日本語は同じ英語の語義を介してつないでいます。
- アイテム、呪文、NPC、地域、勢力の**公式日本語名は存在しません**。ブリザードは他のゲームで一部の日本語名を使っていますが（例：[ハースストーン](https://hearthstone.blizzard.com/ja-jp/news/23706628)の Stormwind →「ストームウィンド」）、WoW クライアントの訳ではないため取り込んでいません。
- ゲーム名称の索引や WoW スラング用語集から WoW 固有の用語だと分かったものの、辞書に日本語訳がない場合は、訳をでっち上げずに「**WoW用語（辞書に日本語訳なし）**」と表示します。
- `/wd` の辞書ウィンドウでは日本語を入力して逆引きできます（例：オオカミ → wolf）。

CurseForge で「WowDict: Any → 日本語」をインストールしてください（WowDict 本体も自動でインストールされます）。

## 機能

- カーソル下の単語を翻訳：ツールチップ、クエストと会話のテキスト、チャット、ネームプレート、その他の UI。スペースのない中国語は、カーソル位置の文字を中心に単語を区切ります。
- **WoW の名称**：アイテム、呪文、NPC、地域、勢力の公式名称を、ゲーム自体のデータから全クライアント言語分収録しています（例：Stormwind City → 暴风城 / Sturmwind / Ventormenta）。WoW にしかない単語は名称から学習し（Nightsaber → 夜刃豹）、「WoW独自の単語」と表示します。日本語向けには前述のとおり公式名がありません。
- **WoW スラング**：各クライアント言語のプレイヤー用語を手作業でまとめた用語集です（ロール、プル、ルール、キャリー、ゴールドレイド、PvP など）。
- **辞書ウィンドウ**（ミニマップボタンまたは `/wd`）：入力中に候補を表示し、選んだ項目の全文を横に表示します。翻訳先の言語から逆引きもできます。
- **単語帳**：単語に2秒カーソルを合わせるか、辞書ウィンドウで単語の横の星をクリックすると、その文と一緒に単語帳に追加されます。単語帳はCSVテキスト（単語・訳・例文）として書き出し、暗記アプリや表計算ソフトで使えます。
- **ツールチップパネル**：ツールチップの横に、含まれている WoW の名称や WoW 固有の単語を一覧表示します。カーソルを合わせる必要はなく、ゲームパッドでも使えます。
- 単語より先に熟語（look forward to）や名称全体（Thunder Bluff）を照合し、語形変化を原形に戻し（wolves → wolf、went → go）、知っている 2 語をつなげた未知語は分割します（Thistlefur → thistle + fur）。
- 難易度：すべての一般辞書は、原文の言語でのよく使われる度合いを同じ方法で 1〜10 に分類します（1 = 最も一般的、10 = 最もまれ）。設定のスライダーで自分のレベルより易しい単語を隠せます。WoW の名称、WoW 独自の単語、スラングには難易度がありません。詳しくは[英語版 README](README.md#how-difficulty-levels-are-made)をご覧ください。
- 辞書は設定で個別にオフにでき、オフにした辞書は読み込まれません。
- 表示言語は翻訳先の言語に合わせるか、別に設定できます。11 のクライアント言語と日本語に対応し、同梱フォントがすべての文字をカバーします。
- 読み取り専用で taint を起こしません：WowDict は独自のポップアップとパネルだけを使い、ブリザードのフレームや保護されたフレームを変更しません。WoW が必要とするもの以外のグローバル変数も定義しません。

## 使い方

| | |
|---|---|
| Alt を押しながらカーソルを合わせる | カーソル下の単語の訳を表示 |
| `/wd [単語]` | 辞書ウィンドウを開く（単語を指定すると検索） |

その他の設定（検索キー、対象テキスト、ツールチップパネル、言語、辞書と難易度、ミニマップボタン）は設定ウィンドウにあります。辞書ウィンドウの歯車をクリックするか、ミニマップボタンを右クリックしてください。

ツールチップはカーソルが離れると消えます。じっくり読みたいときは **Pin** を割り当ててください（Key Bindings → AddOns → WowDict）。ツールチップがリーダーにコピーされ、その中の単語を 1 つずつ調べられます。

### ゲームパッド（WoW Forever）

**Pin**、**Next word**、**Previous word** をゲームパッドのボタンに割り当てます（Key Bindings → AddOns → WowDict）。Pin は表示中のツールチップ（または選択中の要素のテキスト）をリーダーにコピーし、Next word / Previous word で単語を順に移動します。

## 言語と辞書

WowDict はクライアントからゲームの言語を読み取ります。翻訳先の言語は設定で選びます（辞書がインストールされている言語から選択）。その言語の組み合わせに必要な辞書だけを読み込みます。WowDict と言語パック（CurseForge の「WowDict: Any → <言語>」）をインストールすると、インストールした言語が自動的に選ばれます。言語パックがない間は単語検索はオフのままです。

| パック | 出典 | ライセンス |
|---|---|---|
| `WowDict_ECDICT_enUS_zhCN`、`WowDict_ECDICT_Reverse_enUS_zhCN` | [ECDICT](https://github.com/skywind3000/ECDICT)：英語 ↔ 中国語、難易度付き | 語釈 MIT、頻度レベルと順位 CC BY-SA 4.0 |
| `WowDict_CEDICT_zhCN_enUS`、`..._zhTW_enUS` | [CC-CEDICT](https://www.mdbg.net/chinese/dictionary?page=cc-cedict)：中国語 → 英語 | CC BY-SA 4.0 |
| `WowDict_HanDeDict_*` | [HanDeDict](https://github.com/zydeo/HanDeDict)：中国語 ↔ ドイツ語 | CC BY-SA |
| `WowDict_Wiktionary_<元>_<先>` | [ウィクショナリー](https://www.wiktionary.org/)（[kaikki.org](https://kaikki.org/) 経由）：各言語 → 英語、英語 → 各言語（日本語を含む）、その他の組み合わせは英語の翻訳表でつないだもの | CC BY-SA |
| `WowDict_WoW_<言語>`、`WowDict_WoWNames_<言語>` | 全製品のゲームデータにある公式名称、11 のクライアント言語（日本語はなし） | Blizzard Entertainment |
| `WowDict_Glossary` | 手作業でまとめた WoW スラング、11 のクライアント言語 | MIT |

言語の組み合わせごとの収録状況、パックの形式、開発方法は[英語版 README](README.md)をご覧ください。

## ライセンス

MIT。辞書データ：ECDICT の語釈は MIT。CC-CEDICT、HanDeDict、ウィクショナリーは CC BY-SA で、それらから作ったパックも CC BY-SA です。すべての一般辞書（ECDICT を含む）の難易度と逆引きの順位は wordfreq の CC BY-SA 4.0 の頻度データに基づきます（クレジットは LICENSE を参照）。WoW の名称は Blizzard Entertainment のゲームデータです。同梱フォントは Noto Sans SC / TC / KR / JP と Noto Sans から派生したもので、SIL Open Font License 1.1 に従います。
