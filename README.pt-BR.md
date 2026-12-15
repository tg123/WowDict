# WowDict

[English](README.md) · [简体中文](README.zh-CN.md) · [繁體中文](README.zh-TW.md) · [한국어](README.ko.md) · [Deutsch](README.de.md) · [Français](README.fr.md) · [Español](README.es.md) · [Italiano](README.it.md) · **Português** · [Русский](README.ru.md)

Tradução ao passar o mouse para World of Warcraft: segure **Alt** e aponte para qualquer palavra da interface para ver a tradução, no estilo dos clássicos dicionários de "captura de tela". Funciona entre todos os onze idiomas dos clientes de WoW, com dicionários em forma de módulos.

Um único pacote funciona em todos os clientes atuais: Retail, WoW Forever (incluindo a interface de controle), Classic Era / Anniversary e os reinos Classic de progressão.

## Recursos

- Traduz a palavra sob o cursor em dicas, textos de missões e diálogos, bate-papo, placas de nome e no restante da interface. O chinês, escrito sem espaços, é segmentado em torno do caractere apontado.
- **Nomes de WoW**: nomes oficiais de itens, feitiços, PNJs, zonas e facções em todos os idiomas do cliente, tirados dos dados do jogo (ex.: Stormwind City → Ventobravo / 暴风城 / Sturmwind). Palavras que só existem em WoW são aprendidas desses nomes (Nightsaber → 夜刃豹) e marcadas como criações de WoW.
- **Gírias de WoW**: um glossário escrito à mão com o jargão dos jogadores em cada idioma: funções, pulls, regras de saque, boost, raides de ouro, JxJ (ex.: boost → 代练 / 쩔 / буст, upar, farmar).
- **Janela de dicionário** (botão do minimapa ou `/wd`): sugestões enquanto você digita, o verbete completo ao lado da lista e busca reversa a partir do idioma de tradução.
- **Painel de dicas**: um pequeno painel ao lado das dicas lista os nomes e palavras próprias de WoW que elas contêm, sem precisar apontar; também funciona com controle.
- Expressões ("look forward to") e nomes completos ("Thunder Bluff") são buscados antes das palavras soltas; formas flexionadas são reduzidas (wolves → wolf, went → go); palavras desconhecidas formadas por duas conhecidas são separadas (Thistlefur → thistle + fur).
- Níveis de dificuldade: dicionários que classificam as palavras (1 = mais comum, 10 = mais rara) ganham um controle deslizante que oculta palavras abaixo do seu nível.
- Cada dicionário pode ser desativado nas opções; um módulo desativado nunca é carregado.
- A interface segue o idioma de tradução ou é configurada à parte. Os onze idiomas do cliente estão traduzidos e uma fonte incluída cobre todas as escritas.
- Somente leitura e sem "taint": o WowDict usa janelas próprias e nunca altera quadros da Blizzard nem quadros protegidos. Não define variáveis globais além das exigidas pelo WoW.

## Uso

| | |
|---|---|
| Alt + passar o mouse | Mostra a tradução da palavra sob o cursor |
| `/wd [palavra]` | Abre a janela de dicionário (e busca a palavra) |

Todo o resto (tecla, fontes de texto, painel de dicas, idiomas, dicionários e dificuldade, botão do minimapa) fica na janela de opções: a engrenagem na janela de dicionário ou clique direito no botão do minimapa.

As dicas somem quando o mouse sai do elemento. Associe uma tecla a **Fixar** (Atalhos → AddOns → WowDict): a dica é copiada para o leitor, onde cada palavra pode ser apontada com calma.

### Controle (WoW Forever)

Associe **Fixar**, **Próxima palavra** e **Palavra anterior** a botões do controle (Atalhos → AddOns → WowDict): Fixar copia a dica visível (ou o texto do elemento selecionado) para o leitor, e Próxima / Palavra anterior percorrem as palavras.

## Idiomas e dicionários

O WowDict lê o idioma do jogo no cliente; o idioma de tradução é escolhido nas opções (qualquer idioma com módulos instalados). Só os módulos desse par são carregados. Instale o WowDict e um pacote de idioma ("WowDict: Any → <idioma>" no CurseForge); um idioma instalado é escolhido automaticamente. Sem pacote de idioma, a consulta de palavras fica desligada até você instalar um.

| Módulos | Fonte | Licença |
|---|---|---|
| `WowDict_ECDICT_enUS_zhCN`, `WowDict_ECDICT_Reverse_enUS_zhCN` | [ECDICT](https://github.com/skywind3000/ECDICT): inglês ↔ chinês, com níveis de dificuldade | MIT |
| `WowDict_CEDICT_zhCN_enUS`, `..._zhTW_enUS` | [CC-CEDICT](https://www.mdbg.net/chinese/dictionary?page=cc-cedict): chinês → inglês | CC BY-SA 4.0 |
| `WowDict_HanDeDict_*` | [HanDeDict](https://github.com/zydeo/HanDeDict): chinês ↔ alemão | CC BY-SA |
| `WowDict_Wiktionary_<origem>_<destino>` | [Wikcionário](https://www.wiktionary.org/) via [kaikki.org](https://kaikki.org/): cada idioma → inglês, inglês → todos, outros pares ligados pelas tabelas de tradução em inglês | CC BY-SA |
| `WowDict_WoW_<idioma>`, `WowDict_WoWNames_<idioma>` | Nomes oficiais dos dados de jogo de todos os produtos, nos 11 idiomas do cliente | Blizzard Entertainment |
| `WowDict_Glossary` | Gírias de WoW escritas à mão, nos 11 idiomas do cliente | MIT |

Cobertura por par de idiomas, formato dos módulos e desenvolvimento: veja o [README em inglês](README.md).

## Licença

MIT. Dados dos dicionários: ECDICT (MIT); CC-CEDICT, HanDeDict e Wikcionário são CC BY-SA, assim como os módulos gerados a partir deles. Os nomes de WoW são dados de jogo da Blizzard Entertainment. A fonte incluída deriva de Noto Sans SC / TC / KR e Noto Sans (SIL Open Font License 1.1).
