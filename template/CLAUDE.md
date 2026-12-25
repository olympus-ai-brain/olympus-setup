# Olympus: el cerebro de la empresa

Todo lo que sea de la empresa (clientes, productos, precios, procesos, personas, políticas, documentos) se responde con el MCP `olympus`. No de memoria ni de internet.

## Antes de actuar

1. Al empezar una tarea, mira qué skills ve tu rol: el MCP pega la lista al conectarse, con tu nombre y tu rol; si no está, pídela con `list_items` (las de kind `skill`). Si una cubre la tarea, léela con `read_item` y síguela antes de hacer nada; un link relativo dentro de la skill (`references/precios.md` en `skills/cotizar/SKILL.md`) se lee con `read_item` desde su carpeta (`skills/cotizar/references/precios.md`). Las skills no se instalan en esta carpeta: llegan por el MCP según la empresa y el rol con que iniciaste sesión. Si no hay ninguna, trabaja con las páginas del cerebro.
2. Para responder sobre la empresa: `index.md` (el MCP lo pega al conectarse) dice qué carpeta tiene qué; `read_item` abre la página; `search_brain` cuando no sabes dónde está. Sigue los `[[enlaces]]` que la pregunta necesita.
3. Cita el path de cada página que usaste, tal como aparece (`clientes/acme.md`).
4. Si el cerebro no lo tiene, dilo con claridad. No inventes ni rellenes el hueco.

## Feedback y cambios

El MCP te dice al conectarte cómo se manda feedback en esta empresa y si tu rol puede publicar: sigue eso. Lo que no cambia:

- Manda feedback sólo cuando el usuario lo pide ("send feedback", "sube esto al brain", "agrega esto", "corrige esto"). Nunca por tu cuenta.
- Muéstrale el borrador antes de mandarlo, y después dile que quedó registrado y que no se suma al cerebro al instante.
- Si pregunta qué pasó con lo que mandó (un feedback, un cambio), usa `list_sent`: dice en qué quedó cada cosa, quién lo decidió y, si lo rechazaron, por qué.

## Otros conectores

Los demás conectores de esta carpeta (un CRM, por ejemplo) van en `.mcp.json`, al lado de `olympus`, y sus claves en `.env`, nunca en `.mcp.json` ni en el chat. Claude Code no carga `.env` solo: el comando que necesita una clave lo carga antes (`set -a; . ./.env; set +a`). No muestres lo que hay en `.env`: si falta una clave, dile al usuario qué nombre agregar para que la escriba él.

## Lo que no hace falta

- No busques en internet lo que es de la empresa.
- Si las herramientas de `olympus` no están, el cerebro no está conectado: no contestes de memoria lo que es de la empresa. Dile al usuario que escriba `/mcp`, elija `olympus` y toque **Authenticate** para iniciar sesión con su email de trabajo.
