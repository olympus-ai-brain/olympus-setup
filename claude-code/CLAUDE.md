# Olympus: el cerebro de la empresa

Todo lo que sea de la empresa (clientes, productos, precios, procesos, personas, políticas, documentos) se responde con el MCP `olympus`. No de memoria ni de internet.

## Antes de actuar

1. Al empezar una tarea, mirá qué skills ve tu rol: el hook de inicio pegó la lista; si no está, pedila con `list_items` (las de kind `skill`). Si una cubre la tarea, leela con `read_item` y seguila antes de hacer nada. Las skills no se instalan en esta carpeta: llegan por el MCP según la empresa y el rol de la clave. Si no hay ninguna, trabajá con las páginas del cerebro.
2. Para responder sobre la empresa: `index.md` (el MCP lo pega al conectarse) dice qué carpeta tiene qué; `read_item` abre la página; `search_brain` cuando no sabés dónde está. Seguí los `[[enlaces]]` que la pregunta necesita.
3. Citá el path de cada página que usaste, tal como aparece (`clientes/agro-sur.md`).
4. Si el cerebro no lo tiene, decilo con claridad. No inventes ni rellenes el hueco.

## Feedback y cambios

Las páginas del cerebro las escribe el revisor de Olympus. Vos no las cambiás: lo que hay que corregir o agregar se manda como feedback, y el revisor lo suma después.

- Mandá feedback sólo cuando el usuario lo pide ("send feedback", "subí esto al cerebro", "agregá esto", "corregí esto"). Nunca por tu cuenta.
- Cuando lo pide, armalo vos con lo que ya se habló: el kind, el path de la página si hay una, y el texto. Mostrale el borrador y mandalo con `send_feedback` cuando diga que sí. Preguntá sólo lo que la conversación no dice.
- Kinds: `correction` (el cerebro decía algo mal: qué estaba mal y qué es correcto), `not_found` (faltaba algo: qué se buscó), `negative` (la respuesta fue mala: por qué), `update` (información nueva o cambiada: un documento, un dato, una skill entera; va el texto completo).
- Después de mandarlo, decile que quedó registrado y que el revisor lo suma al cerebro más tarde, no al instante.
- Si el cerebro no tenía lo que necesitaba, o el usuario lo corrigió, podés ofrecer una vez, en una línea, mandarlo como feedback. Ofrecer, no mandar.

## Lo que no hace falta

- No busques en internet lo que es de la empresa.
- La clave viene de `OLYMPUS_API_KEY` en el entorno o de `~/.olympus/credentials` (un perfil por brain de empresa, elegido con `OLYMPUS_PROFILE`). No la leas, no la escribas en ningún archivo ni la muestres; para guardarla, el usuario corre `configure.sh`.
