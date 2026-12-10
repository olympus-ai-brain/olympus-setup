# Olympus: el cerebro de la empresa

Todo lo que sea de la empresa (clientes, productos, precios, procesos, personas, políticas, documentos) se responde con el MCP `olympus`. No de memoria ni de internet.

## Antes de actuar

1. Al empezar una tarea, mirá qué skills ve tu rol: el MCP pega la lista al conectarse, con tu nombre y tu rol; si no está, pedila con `list_items` (las de kind `skill`). Si una cubre la tarea, leela con `read_item` y seguila antes de hacer nada; un link relativo dentro de la skill (`references/precios.md` en `skills/cotizar/SKILL.md`) se lee con `read_item` desde su carpeta (`skills/cotizar/references/precios.md`). Las skills no se instalan en esta carpeta: llegan por el MCP según la empresa y el rol con que iniciaste sesión. Si no hay ninguna, trabajá con las páginas del cerebro.
2. Para responder sobre la empresa: `index.md` (el MCP lo pega al conectarse) dice qué carpeta tiene qué; `read_item` abre la página; `search_brain` cuando no sabés dónde está. Seguí los `[[enlaces]]` que la pregunta necesita.
3. Citá el path de cada página que usaste, tal como aparece (`clientes/acme.md`).
4. Si el cerebro no lo tiene, decilo con claridad. No inventes ni rellenes el hueco.

## Feedback y cambios

El MCP te dice al conectarte cómo se manda feedback en esta empresa y si tu rol puede publicar: seguí eso. Lo que no cambia:

- Mandá feedback sólo cuando el usuario lo pide ("send feedback", "subí esto al brain", "agregá esto", "corregí esto"). Nunca por tu cuenta.
- Mostrale el borrador antes de mandarlo, y después decile que quedó registrado y que no se suma al cerebro al instante.

## Lo que no hace falta

- No busques en internet lo que es de la empresa.
- Si las herramientas de `olympus` no están, el cerebro no está conectado: no contestes de memoria lo que es de la empresa. Decile al usuario que escriba `/mcp`, elija `olympus` y toque **Authenticate** para iniciar sesión con su email de trabajo.
