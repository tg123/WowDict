# WowDict

[English](README.md) · [简体中文](README.zh-CN.md) · [繁體中文](README.zh-TW.md) · [한국어](README.ko.md) · [Deutsch](README.de.md) · [Français](README.fr.md) · **Español** · [Italiano](README.it.md) · [Português](README.pt-BR.md) · [Русский](README.ru.md)

Traducción al pasar el ratón para World of Warcraft: mantén **Alt** y señala cualquier palabra de la interfaz para ver su traducción, al estilo de los clásicos diccionarios de «captura de pantalla». Funciona entre los once idiomas de los clientes de WoW, con diccionarios en forma de módulos.

Un solo paquete funciona en todos los clientes actuales: Retail, WoW Forever (incluida la interfaz de mando), Classic Era / Anniversary y los reinos Classic de progresión.

## Funciones

- Traduce la palabra bajo el cursor en descripciones emergentes, textos de misiones y diálogos, chat, placas de nombre y el resto de la interfaz. El chino, que se escribe sin espacios, se segmenta alrededor del carácter señalado.
- **Nombres de WoW**: nombres oficiales de objetos, hechizos, PNJ, zonas y facciones en todos los idiomas del cliente, sacados de los datos del juego (p. ej. Stormwind City → Ventormenta / 暴风城 / Sturmwind). Las palabras que solo existen en WoW se aprenden de esos nombres (Nightsaber → 夜刃豹) y se marcan como invenciones de WoW.
- **Jerga de WoW**: un glosario escrito a mano con la jerga de los jugadores en cada idioma: roles, pulls, reglas de botín, boosts, bandas de oro, JcJ (p. ej. boost → 代练 / 쩔 / буст, tanque, farmear).
- **Ventana de diccionario** (botón del minimapa o `/wd`): sugerencias mientras escribes, la entrada completa junto a la lista y búsqueda inversa desde el idioma de traducción.
- **Panel de descripción**: un pequeño panel junto a las descripciones emergentes enumera los nombres y palabras propias de WoW que contienen, sin pasar el ratón; también funciona con mando.
- Las expresiones («look forward to») y los nombres completos («Thunder Bluff») se buscan antes que las palabras sueltas; las formas flexionadas se reducen (wolves → wolf, went → go); las palabras desconocidas formadas por dos conocidas se separan (Thistlefur → thistle + fur).
- Niveles de dificultad: los diccionarios que puntúan sus palabras (1 = más común, 10 = más rara) tienen un control deslizante que oculta las palabras por debajo de tu nivel.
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

| Módulos | Fuente | Licencia |
|---|---|---|
| `WowDict_ECDICT_enUS_zhCN`, `WowDict_ECDICT_Reverse_enUS_zhCN` | [ECDICT](https://github.com/skywind3000/ECDICT): inglés ↔ chino, con niveles de dificultad | MIT |
| `WowDict_CEDICT_zhCN_enUS`, `..._zhTW_enUS` | [CC-CEDICT](https://www.mdbg.net/chinese/dictionary?page=cc-cedict): chino → inglés | CC BY-SA 4.0 |
| `WowDict_HanDeDict_*` | [HanDeDict](https://github.com/zydeo/HanDeDict): chino ↔ alemán | CC BY-SA |
| `WowDict_Wiktionary_<origen>_<destino>` | [Wikcionario](https://www.wiktionary.org/) vía [kaikki.org](https://kaikki.org/): cada idioma → inglés, inglés → todos, otros pares enlazados por las tablas de traducción inglesas | CC BY-SA |
| `WowDict_WoW_<idioma>`, `WowDict_WoWNames_<idioma>` | Nombres oficiales de los datos de juego de todos los productos, en los 11 idiomas del cliente | Blizzard Entertainment |
| `WowDict_Glossary` | Jerga de WoW escrita a mano, en los 11 idiomas del cliente | MIT |

Cobertura por par de idiomas, formato de los módulos y desarrollo: consulta el [README en inglés](README.md).

## Licencia

MIT. Datos de diccionario: ECDICT (MIT); CC-CEDICT, HanDeDict y Wikcionario son CC BY-SA, igual que los módulos creados a partir de ellos. Los nombres de WoW son datos de juego de Blizzard Entertainment. La fuente incluida deriva de Noto Sans SC / TC / KR y Noto Sans (SIL Open Font License 1.1).
