# Questie para WoW MoP 5.4.8 (adaptación no oficial)

[Questie](https://github.com/Questie/Questie) 12.22.0 y su base de datos QuestieDB 1.1.16, adaptados a World of Warcraft: Mists of Pandaria **5.4.8 (18414)**.

**No es un proyecto del equipo de Questie.** No les pidas ayuda con esta versión.

Muestra en el mapa y el minimapa las misiones disponibles, sus objetivos y dónde entregarlas. Incluye rastreador, diario de misiones, buscador y ayuda al pasar el ratón.

## Instalación

1. En esta página, pulsa **Code → Download ZIP** y descomprime el archivo.
2. Copia las carpetas `Questie` y `QuestieDB` dentro de `Interface\AddOns` de tu juego. Hacen falta las dos.
3. Cierra el juego por completo, vuelve a abrirlo y activa **Questie** y **QuestieDB** en la lista de addons.

QuestieTrace no hace falta: solo recoge datos para los desarrolladores de Questie.

## Uso

| Acción | Qué hace |
|---|---|
| Clic izquierdo en el botón del minimapa | Abre el diario de misiones |
| Clic derecho | Abre el menú |
| Mayús + clic izquierdo | Abre las opciones |
| `/questie help` | Lista los comandos |

## Limitaciones en 5.4.8

- «Ocultar iconos en zonas sin explorar» no tiene efecto.
- No hay iconos en las placas de nombre ni rutas de patrulla en el minimapa.
- La Isla Intemporal no aparece en el mapa del continente.
- El rastreador no tiene cronómetro de modo desafío.
- Los datos vienen de MoP Classic, así que tu servidor puede ser distinto.

## Cambios respecto al original

- `Questie/MoP548` y `QuestieDB/MoP548`: funciones que faltan en este cliente y datos ya preparados para él.
- Iconos PNG convertidos a TGA.
- Retoques puntuales en algunos archivos de `Modules`, y sin los archivos de otras versiones del juego.

## Créditos y licencia

Questie y QuestieDB son obra de sus autores: Aero, Logon, Muehe, TheCrux, BreakBB, Drejjmit, Dyaxler, Cheeq, TechnoHunter, Yttrium y colaboradores. El nombre y el logotipo de Questie son suyos.

Se distribuye bajo [GPL-3.0](LICENSE), con las salvedades de [Questie/LICENSE.md](Questie/LICENSE.md) y [QuestieDB/LICENSE.md](QuestieDB/LICENSE.md). Las bibliotecas de `Questie/Libs` y los iconos tienen sus propias licencias.

---

**English:** *Unofficial* port of Questie 12.22.0 and QuestieDB 1.1.16 to MoP 5.4.8 (18414). Copy both the `Questie` and `QuestieDB` folders into `Interface\AddOns` and restart the game. Not affiliated with or supported by the Questie team.
