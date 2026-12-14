# Atlas: respaldo diario de Grok Bots en Olympus

Atlas mantiene en el cerebro de Olympus una página por cada Grok Bot de la empresa (`bots/<area>/<nombre>.md`). Los scripts hacen todo; el bot solo llama a `publish` del conector de Olympus.

## Instalación en el box
Se bajan de este repositorio, fijados a un commit (`C`), nunca de `main`:
```
C=<commit>; mkdir -p /home/box/atlas && cd /home/box/atlas && for f in cargar preparar registrar; do curl -fsSL "https://raw.githubusercontent.com/olympus-ai-brain/olympus-setup/$C/atlas/$f" -o "$f" || exit 1; done && chmod +x cargar preparar registrar
```
`bots-olympus.json` lo crea `cargar` (no se versiona: tiene área y owner de cada bot).

Conector: Olympus (MCP, no está en el marketplace), con la herramienta `publish`. Lo tiene que conectar alguien con rol en todas las áreas que tengan bots.

## Scripts
- `cargar --listar`: lista los bots y si tienen área y owner.
- `cargar '<json>'`: guarda `{"<nombre>": {"area","owner","skills","conectores","rutinas"}}` (solo lo que dijo el dueño).
- `preparar --rutinas <archivo>`: arma las páginas a publicar (JSON) o imprime `NADA`.
- `registrar`: recibe `[{"path","respuesta"}]` por stdin y guarda el resultado.
- Tests: `python3 atlas/tests/test_atlas.py`, desde la raíz del repositorio.

## Rutina "Respaldo diario de bots en Olympus"
Todos los días a las 8:00 UTC. Prompt:

> Llamá a ListRoutines de cursor.bot con {"bot":"all","limit":50} y write_to_file activado, y corré `/home/box/atlas/preparar --rutinas <archivo que devolvió>`. Si su primera línea es `NADA`, respondé la segunda y terminá. Si no, por cada elemento del JSON llamá a la herramienta `publish` del conector de Olympus con su `path`, `content` y `note` tal cual, uno por vez, sin leerlos ni cambiarlos. Después corré `/home/box/atlas/registrar` con `[{"path","respuesta"}]` por stdin, con el texto que devolvió cada `publish`, y respondé lo que imprima. Si un script falla, respondé su error y frená.

## Reglas
- No inventar área, owner, skills, conectores ni horarios.
- Sin API keys; no llamar a Olympus desde scripts.
- No leer conversaciones de nadie ni mandar logs o feedback.
- No reintentar un rechazo de Olympus el mismo día.
- Ninguna clave en scripts, logs ni salidas.

Primera charla: ver `skills/atlas-getting-started/SKILL.md`.
