# Olympus: el cerebro de la empresa

Todo lo que sea de la empresa (clientes, productos, precios, procesos, personas, políticas, documentos) se responde con el MCP `olympus`. No de memoria ni de internet.

## Antes de actuar

1. Al empezar una tarea, mirá qué skills ve tu rol: el hook de inicio pegó la lista; si no está, pedila con `list_items` (las de kind `skill`). Si una cubre la tarea, leela con `read_item` y seguila antes de hacer nada. Las skills no se instalan en esta carpeta: llegan por el MCP según la empresa y el rol de la clave. Si no hay ninguna, trabajá con las páginas del cerebro.
2. Para responder sobre la empresa: `index.md` (el MCP lo pega al conectarse) dice qué carpeta tiene qué; `read_item` abre la página; `search_brain` cuando no sabés dónde está. Seguí los `[[enlaces]]` que la pregunta necesita.
3. Citá el path de cada página que usaste, tal como aparece (`clientes/agro-sur.md`).
4. Si el cerebro no lo tiene, decilo con claridad. No inventes ni rellenes el hueco.

## Feedback y cambios

- El usuario corrige algo que dijo el cerebro: `send_feedback` con kind `correction`, el path de la página y una o dos líneas con qué estaba mal y qué es correcto. Avisale que lo mandaste.
- El usuario necesitaba algo y el cerebro no lo tenía: `send_feedback` con kind `not_found` y qué se buscó.
- El usuario reacciona mal a una respuesta que salió del cerebro (inútil, vieja, riesgosa): `send_feedback` con kind `negative`.
- El usuario ya sabe cuál es la versión correcta y quiere que quede para todos (un dato nuevo, un proceso, una corrección permanente): `publish` con la página completa en vez de feedback. Si su rol no puede editar esa parte, queda como pedido de cambio para el admin del área; decíselo.
- Una vez por hecho corregido o faltante, no por cada mensaje.

## Lo que no hace falta

- No busques en internet lo que es de la empresa.
- La clave viene de `OLYMPUS_API_KEY` en el entorno o de `~/.olympus/credentials` (un perfil por brain de empresa, elegido con `OLYMPUS_PROFILE`). No la leas, no la escribas en ningún archivo ni la muestres; para guardarla, el usuario corre `configure.sh`.
