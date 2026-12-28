# WowDict

[English](README.md) · [简体中文](README.zh-CN.md) · [繁體中文](README.zh-TW.md) · [한국어](README.ko.md) · [日本語](README.ja.md) · [Deutsch](README.de.md) · [Français](README.fr.md) · [Español](README.es.md) · [Italiano](README.it.md) · **Português** · [Русский](README.ru.md)

Tradução ao passar o mouse para World of Warcraft: segure **Alt** e aponte para qualquer palavra da interface para ver a tradução, no estilo dos clássicos dicionários de "captura de tela". Funciona entre todos os onze idiomas dos clientes de WoW, com dicionários em forma de módulos.

Um único pacote funciona em todos os clientes atuais: Retail, WoW Forever (incluindo a interface de controle), Classic Era / Anniversary e os reinos Classic de progressão.

## Recursos

- Traduz a palavra sob o cursor em dicas, textos de missões e diálogos, bate-papo, placas de nome e no restante da interface. O chinês, escrito sem espaços, é segmentado em torno do caractere apontado.
- **Nomes de WoW**: nomes oficiais de itens, feitiços, PNJs, zonas e facções em todos os idiomas do cliente, tirados dos dados do jogo (ex.: Stormwind City → Ventobravo / 暴风城 / Sturmwind). Palavras que só existem em WoW são aprendidas desses nomes (Nightsaber → 夜刃豹) e marcadas como criações de WoW.
- **Gírias de WoW**: um glossário escrito à mão com o jargão dos jogadores em cada idioma: funções, pulls, regras de saque, boost, raides de ouro, JxJ (ex.: boost → 代练 / 쩔 / буст, upar, farmar).
- **Janela de dicionário** (botão do minimapa ou `/wd`): sugestões enquanto você digita, o verbete completo ao lado da lista e busca reversa a partir do idioma de tradução.
- **Lista de palavras**: pare o cursor sobre uma palavra por dois segundos, ou clique na estrela ao lado na janela de dicionário, para adicioná-la à sua lista com a frase onde apareceu. A lista pode ser exportada como texto CSV (palavra, tradução, contexto) para apps de flashcards ou planilhas; também é possível importar esse CSV ou uma lista simples com uma palavra por linha.
- **Flashcards**: um pequeno cartão móvel percorre sua lista de palavras enquanto você joga (ative na aba da lista ou nas opções). Ele mostra a palavra com a frase e, alguns segundos depois, a tradução. O intervalo, a duração e o atraso da tradução são ajustáveis. Passe o mouse sobre o cartão para segurá-lo e responder "Já sei" ou "Ainda não": palavras conhecidas aparecem menos.
- **Quiz**: escolha a tradução de uma palavra da sua lista entre quatro respostas (aba da lista ou tecla de atalho). As respostas erradas vêm da sua lista e dos dicionários, com classe gramatical e dificuldade parecidas. Escolha quantas palavras tem cada rodada (5, 10, 20 ou todas). Cada uma aparece uma vez, e o fim mostra os acertos e as palavras erradas. As respostas também contam para os flashcards: palavras acertadas aparecem menos.
- **Painel de dicas**: um pequeno painel ao lado das dicas lista os nomes e palavras próprias de WoW que elas contêm, sem precisar apontar; também funciona com controle.
- Expressões ("look forward to") e nomes completos ("Thunder Bluff") são buscados antes das palavras soltas; formas flexionadas são reduzidas (wolves → wolf, went → go); palavras desconhecidas formadas por duas conhecidas são separadas (Thistlefur → thistle + fur).
- Níveis de dificuldade: todos os dicionários gerais classificam as palavras de cada idioma de 1 (mais comum) a 10 (mais rara) com o mesmo método. Um controle deslizante nas opções oculta palavras abaixo do seu nível. Nomes de WoW, palavras inventadas de WoW e gírias de jogadores não têm nível. Veja “Como os níveis de dificuldade são calculados” abaixo.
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

O japonês (`jaJP`) é um pacote de dicionário geral à parte, não um idioma do cliente de WoW. As traduções vêm do Wikcionário (via kaikki.org), e o `/wd` aceita japonês na busca reversa. A Blizzard usa alguns nomes japoneses em outros jogos (por exemplo, "ストームウィンド" para Stormwind em [Hearthstone](https://hearthstone.blizzard.com/ja-jp/news/23706628)); eles não são traduções do cliente de WoW e não são importados. Quando o índice de nomes ou o glossário de gírias reconhece um termo de WoW sem tradução para japonês, ele é marcado como tal. Instale "WowDict: Any → 日本語" pelo CurseForge.

| Módulos | Fonte | Licença |
|---|---|---|
| `WowDict_ECDICT_enUS_zhCN`, `WowDict_ECDICT_Reverse_enUS_zhCN` | [ECDICT](https://github.com/skywind3000/ECDICT): inglês ↔ chinês, com níveis de dificuldade | Definições MIT; níveis e ordem de frequência CC BY-SA 4.0 |
| `WowDict_CEDICT_zhCN_enUS`, `..._zhTW_enUS` | [CC-CEDICT](https://www.mdbg.net/chinese/dictionary?page=cc-cedict): chinês → inglês | CC BY-SA 4.0 |
| `WowDict_HanDeDict_*` | [HanDeDict](https://github.com/zydeo/HanDeDict): chinês ↔ alemão | CC BY-SA |
| `WowDict_Wiktionary_<origem>_<destino>` | [Wikcionário](https://www.wiktionary.org/) via [kaikki.org](https://kaikki.org/): cada idioma → inglês, inglês → todos, outros pares ligados pelas tabelas de tradução em inglês | CC BY-SA |
| `WowDict_WoW_<idioma>`, `WowDict_WoWNames_<idioma>` | Nomes oficiais dos dados de jogo de todos os produtos, nos 11 idiomas do cliente | Blizzard Entertainment |
| `WowDict_Glossary` | Gírias de WoW escritas à mão, nos 11 idiomas do cliente | MIT |

Cobertura por par de idiomas, formato dos módulos e desenvolvimento: veja o [README em inglês](README.md).

### Como os níveis de dificuldade são calculados

Os níveis indicam o quanto uma palavra é **comum** no próprio idioma, com base na frequência em corpora de textos. Não são níveis de aprendizado ou de exame como o QECR ou o HSK. `tools/difficulty.py` os calcula na geração dos módulos, com o mesmo método para todos os idiomas e todos os dicionários gerais:

1. **A palavra de origem é avaliada, não a tradução.** Uma palavra é avaliada no idioma em que está escrita (o do texto do jogo). Uma palavra alemã tem o mesmo nível nos dicionários alemão → chinês e alemão → francês; dicionários ligados pelo inglês nunca usam a palavra inglesa intermediária.
2. **Dados de frequência:** [wordfreq 3.1.1](https://github.com/rspeer/wordfreq), que combina vários corpora (Wikipédia, legendas, notícias, textos da web e outros, conforme o idioma). Cada idioma usa a própria lista. O espanhol (esES/esMX) compartilha uma lista, assim como o chinês simplificado e o tradicional (o wordfreq converte caracteres tradicionais em simplificados).
3. **Escala Zipf:** o wordfreq expressa a frequência como valor Zipf, o logaritmo na base 10 das ocorrências por bilhão de palavras. Zipf 6 equivale a cerca de uma vez a cada mil palavras e Zipf 3 a uma vez por milhão; cada passo de 1 é um fator de dez.
4. **Níveis:** todos os idiomas usam os mesmos limites:

   | Nível | Zipf | Pelo menos uma vez a cada |
   |---|---|---|
   | 1 | ≥ 5.5 | 3.200 palavras |
   | 2 | 5.0–5.5 | 10.000 palavras |
   | 3 | 4.7–5.0 | 20.000 palavras |
   | 4 | 4.4–4.7 | 40.000 palavras |
   | 5 | 4.1–4.4 | 80.000 palavras |
   | 6 | 3.8–4.1 | 160.000 palavras |
   | 7 | 3.5–3.8 | 320.000 palavras |
   | 8 | 3.2–3.5 | 640.000 palavras |
   | 9 | 3.0–3.2 | 1.000.000 palavras |
   | 10 | < 3.0 ou fora da lista | mais rara |

5. **Expressões e formas flexionadas:** expressões (“look forward to”) usam a estimativa combinada do wordfreq para suas palavras; antes, o chinês é segmentado com jieba e o coreano com MeCab. Formas flexionadas que remetem a uma forma base (“went” → “go”) mostram o verbete e o nível da forma base. No dicionário inglês-chinês, formas flexionadas com verbete próprio ficam com o mais fácil entre o próprio nível e o da forma base.
6. **Busca reversa:** o dicionário reverso chinês → inglês ordena as palavras inglesas candidatas pelos mesmos níveis e omite as de nível 10.

Gírias de WoW, nomes oficiais de WoW e palavras inventadas de WoW não têm nível, então o controle deslizante nunca os oculta.

Limitações conhecidas:
- Os limites são absolutos, não posições dentro de cada idioma. Idiomas com muitas formas flexionadas ou compostas (alemão, russo, coreano) distribuem a frequência de uma palavra entre suas formas; por isso, suas palavras podem ser classificadas como mais difíceis que palavras inglesas igualmente básicas. É melhor comparar níveis dentro de um mesmo idioma.
- Palavras ausentes da lista de frequências ficam no nível 10, mesmo quando a lista apenas não as inclui.
- A frequência reflete textos gerais: palavras comuns em WoW, mas raras em outros contextos, são classificadas pela frequência geral.

## Licença

MIT. Dados dos dicionários: definições do ECDICT (MIT); CC-CEDICT, HanDeDict e Wikcionário são CC BY-SA, assim como os módulos gerados a partir deles. Os níveis de dificuldade (e a ordem da busca reversa inglês-chinês) vêm de dados do wordfreq sob CC BY-SA 4.0; veja LICENSE. Os nomes de WoW são dados de jogo da Blizzard Entertainment. A fonte incluída deriva de Noto Sans SC / TC / KR / JP e Noto Sans (SIL Open Font License 1.1).
