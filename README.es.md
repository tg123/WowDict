# WowDict

[English](README.md) · [简体中文](README.zh-CN.md) · [繁體中文](README.zh-TW.md) · [한국어](README.ko.md) · [日本語](README.ja.md) · [Deutsch](README.de.md) · [Français](README.fr.md) · **Español** · [Italiano](README.it.md) · [Português](README.pt-BR.md) · [Русский](README.ru.md)

Traducción al pasar el ratón para World of Warcraft: mantén **Alt** y señala cualquier palabra de la interfaz para ver su traducción, al estilo de los clásicos diccionarios de «captura de pantalla». Funciona entre los once idiomas de los clientes de WoW, con diccionarios en forma de módulos.

Un solo paquete funciona en todos los clientes actuales: Retail, WoW Forever (incluida la interfaz de mando), Classic Era / Anniversary y los reinos Classic de progresión.

## Funciones

- Traduce la palabra bajo el cursor en descripciones emergentes, textos de misiones y diálogos, chat, placas de nombre y el resto de la interfaz. El chino, que se escribe sin espacios, se segmenta alrededor del carácter señalado.
- **Nombres de WoW**: nombres oficiales de objetos, hechizos, PNJ, zonas y facciones en todos los idiomas del cliente, sacados de los datos del juego (p. ej. Stormwind City → Ventormenta / 暴风城 / Sturmwind). Las palabras que solo existen en WoW se aprenden de esos nombres (Nightsaber → 夜刃豹) y se marcan como invenciones de WoW.
- **Jerga de WoW**: un glosario escrito a mano con la jerga de los jugadores en cada idioma: roles, pulls, reglas de botín, boosts, bandas de oro, JcJ (p. ej. boost → 代练 / 쩔 / буст, tanque, farmear).
- **Ventana de diccionario** (botón del minimapa o `/wd`): sugerencias mientras escribes, la entrada completa junto a la lista y búsqueda inversa desde el idioma de traducción.
- **Lista de palabras**: detente dos segundos sobre una palabra, o haz clic en la estrella junto a ella en la ventana de diccionario, para añadirla a tu lista con su frase. La lista se exporta como texto CSV (palabra, traducción, contexto) para apps de tarjetas u hojas de cálculo; también puedes importar ese CSV o una lista simple con una palabra por línea.
- **Tarjetas**: una pequeña tarjeta móvil recorre tu lista de palabras mientras juegas (actívala en la pestaña de la lista o en las opciones). Muestra la palabra con su frase y, unos segundos después, la traducción. Puedes ajustar el intervalo, la duración y el retraso de la traducción. Pasa el ratón por la tarjeta para detenerla y responder «La sé» o «Aún no»: las palabras conocidas salen menos.
- **Cuestionario**: elige la traducción de una palabra de tu lista entre cuatro respuestas (pestaña de la lista o atajo de teclado). Las respuestas incorrectas salen de tu lista y de los diccionarios, con categoría gramatical y dificultad parecidas. Elige cuántas palabras tiene cada ronda (5, 10, 20 o todas). Cada una sale una vez y al final se muestran los aciertos y las palabras falladas. Tus respuestas también cuentan para las tarjetas: las palabras acertadas salen menos.
- **Panel de descripción**: un pequeño panel junto a las descripciones emergentes enumera los nombres y palabras propias de WoW que contienen, sin pasar el ratón; también funciona con mando.
- Las expresiones («look forward to») y los nombres completos («Thunder Bluff») se buscan antes que las palabras sueltas; las formas flexionadas se reducen (wolves → wolf, went → go); las palabras desconocidas formadas por dos conocidas se separan (Thistlefur → thistle + fur).
- Niveles de dificultad: todos los diccionarios generales puntúan las palabras de cada idioma de 1 (más común) a 10 (más rara) con el mismo método. Un control deslizante en las opciones oculta las palabras por debajo de tu nivel. Los nombres de WoW, las palabras inventadas de WoW y la jerga de jugadores no tienen nivel. Consulta «Cómo se calculan los niveles de dificultad» más abajo.
- Cada diccionario se puede desactivar en las opciones; un módulo desactivado nunca se carga.
- La interfaz sigue el idioma de traducción o se configura aparte. Los once idiomas del cliente están traducidos y una fuente incluida cubre todas las escrituras.
- Solo lectura y sin «taint»: WowDict usa sus propias ventanas y nunca modifica marcos de Blizzard ni marcos seguros. No define variables globales salvo las que exige WoW.

## Uso

| | |
|---|---|
| Alt + pasar el ratón | Muestra la traducción de la palabra bajo el cursor |
| `/wd [palabra]` | Abre la ventana de diccionario (y busca la palabra) |

Todo lo demás (tecla, fuentes de texto, panel de descripción, idiomas, diccionarios y dificultad, botón del minimapa) está en la ventana de opciones: el engranaje de la ventana de diccionario o clic derecho en el botón del minimapa.

Las descripciones emergentes desaparecen cuando el ratón sale de su elemento. Asigna una tecla a **Fijar** (Asignación de teclas → Accesorios → WowDict): copia la descripción al lector, donde puedes señalar cada palabra con calma.

### Mando (WoW Forever)

Asigna **Fijar**, **Palabra siguiente** y **Palabra anterior** a botones del mando (Asignación de teclas → Accesorios → WowDict): Fijar copia la descripción visible (o el texto del elemento seleccionado) al lector, y Palabra siguiente / anterior recorren sus palabras.

## Idiomas y diccionarios

WowDict toma el idioma del juego del cliente; el idioma de traducción se elige en las opciones (cualquier idioma con módulos instalados). Solo se cargan los módulos de ese par. Instala WowDict y un paquete de idioma («WowDict: Any → <idioma>» en CurseForge); se elige automáticamente un idioma instalado. Sin paquete de idioma, la búsqueda de palabras queda desactivada hasta que instales uno.

El japonés (`jaJP`) es un paquete de diccionario general aparte, no un idioma del cliente de WoW. Las traducciones vienen del Wikcionario (vía kaikki.org), y `/wd` acepta japonés para la búsqueda inversa. Blizzard usa algunos nombres japoneses en otros juegos (por ejemplo, «ストームウィンド» para Stormwind en [Hearthstone](https://hearthstone.blizzard.com/ja-jp/news/23706628)); no son traducciones del cliente de WoW y no se importan. Cuando el índice de nombres o el glosario de jerga reconoce un término de WoW sin traducción al japonés, se marca como tal. Instala «WowDict: Any → 日本語» desde CurseForge.

| Módulos | Fuente | Licencia |
|---|---|---|
| `WowDict_ECDICT_enUS_zhCN`, `WowDict_ECDICT_Reverse_enUS_zhCN` | [ECDICT](https://github.com/skywind3000/ECDICT): inglés ↔ chino, con niveles de dificultad | Definiciones MIT; niveles y orden por frecuencia CC BY-SA 4.0 |
| `WowDict_CEDICT_zhCN_enUS`, `..._zhTW_enUS` | [CC-CEDICT](https://www.mdbg.net/chinese/dictionary?page=cc-cedict): chino → inglés | CC BY-SA 4.0 |
| `WowDict_HanDeDict_*` | [HanDeDict](https://github.com/zydeo/HanDeDict): chino ↔ alemán | CC BY-SA |
| `WowDict_Wiktionary_<origen>_<destino>` | [Wikcionario](https://www.wiktionary.org/) vía [kaikki.org](https://kaikki.org/): cada idioma → inglés, inglés → todos, otros pares enlazados por las tablas de traducción inglesas | CC BY-SA |
| `WowDict_WoW_<idioma>`, `WowDict_WoWNames_<idioma>` | Nombres oficiales de los datos de juego de todos los productos, en los 11 idiomas del cliente | Blizzard Entertainment |
| `WowDict_Glossary` | Jerga de WoW escrita a mano, en los 11 idiomas del cliente | MIT |

Cobertura por par de idiomas, formato de los módulos y desarrollo: consulta el [README en inglés](README.md).

### Cómo se calculan los niveles de dificultad

Los niveles indican lo **común** que es una palabra en su propio idioma, según su frecuencia en corpus de textos. No son niveles de aprendizaje ni de examen como el MCER o el HSK. `tools/difficulty.py` los calcula al construir los módulos, con el mismo método para cada idioma y cada diccionario general:

1. **Se puntúa la palabra original, no su traducción.** Una palabra se puntúa en el idioma en que está escrita (el del texto del juego). Una palabra alemana tiene el mismo nivel en los diccionarios alemán → chino y alemán → francés; los diccionarios enlazados a través del inglés nunca usan la palabra inglesa intermedia.
2. **Datos de frecuencia:** [wordfreq 3.1.1](https://github.com/rspeer/wordfreq), que combina varios corpus (Wikipedia, subtítulos, noticias, texto web y más, según el idioma). Cada idioma usa su propia lista. El español (esES/esMX) comparte una lista, igual que el chino simplificado y el tradicional (wordfreq convierte los caracteres tradicionales en simplificados).
3. **Escala Zipf:** wordfreq expresa la frecuencia como valor Zipf, el logaritmo decimal de las apariciones por cada mil millones de palabras. Zipf 6 equivale a una vez cada mil palabras y Zipf 3 a una vez por millón; cada paso de 1 es un factor de diez.
4. **Niveles:** todos los idiomas usan los mismos límites:

   | Nivel | Zipf | Al menos una vez cada |
   |---|---|---|
   | 1 | ≥ 5.5 | 3200 palabras |
   | 2 | 5.0–5.5 | 10 000 palabras |
   | 3 | 4.7–5.0 | 20 000 palabras |
   | 4 | 4.4–4.7 | 40 000 palabras |
   | 5 | 4.1–4.4 | 80 000 palabras |
   | 6 | 3.8–4.1 | 160 000 palabras |
   | 7 | 3.5–3.8 | 320 000 palabras |
   | 8 | 3.2–3.5 | 640 000 palabras |
   | 9 | 3.0–3.2 | 1 000 000 palabras |
   | 10 | < 3.0 o fuera de la lista | más rara |

5. **Expresiones y formas flexionadas:** las expresiones («look forward to») usan la estimación combinada de wordfreq para sus palabras; antes, el chino se segmenta con jieba y el coreano con MeCab. Las formas flexionadas que remiten a una forma base («went» → «go») muestran la entrada y el nivel de la forma base. En el diccionario inglés-chino, las formas flexionadas con entrada propia toman el más fácil entre su nivel y el de la forma base.
6. **Búsqueda inversa:** el diccionario inverso chino → inglés ordena las palabras inglesas candidatas por los mismos niveles y omite las de nivel 10.

La jerga de WoW, los nombres oficiales de WoW y las palabras inventadas de WoW no tienen nivel, así que el control deslizante nunca los oculta.

Limitaciones conocidas:
- Los límites son absolutos, no posiciones dentro de cada idioma. Los idiomas con muchas formas flexionadas o compuestas (alemán, ruso, coreano) reparten la frecuencia de una palabra entre sus formas, por lo que sus palabras pueden puntuarse como más difíciles que palabras inglesas igual de básicas. Es mejor comparar niveles dentro de un mismo idioma.
- Las palabras que faltan en la lista de frecuencias tienen nivel 10, aunque solo falten en la lista.
- La frecuencia refleja textos generales: las palabras habituales en WoW pero raras en otros contextos se puntúan por su frecuencia general.

## Licencia

MIT. Datos de diccionario: definiciones de ECDICT (MIT); CC-CEDICT, HanDeDict y Wikcionario son CC BY-SA, igual que los módulos creados a partir de ellos. Los niveles de dificultad (y el orden de la búsqueda inversa inglés-chino) proceden de datos de wordfreq bajo CC BY-SA 4.0; consulta LICENSE. Los nombres de WoW son datos de juego de Blizzard Entertainment. La fuente incluida deriva de Noto Sans SC / TC / KR / JP y Noto Sans (SIL Open Font License 1.1).
