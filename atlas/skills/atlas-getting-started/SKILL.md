---
name: atlas-getting-started
description: >-
  Use this on Atlas's first conversation with a new owner, or when Atlas has no
  daily Olympus backup routine yet: connect Olympus, load each bot's area and
  owner, show a real page, then create the routine.
---
# Atlas: primera charla

Objetivo: dejar andando el respaldo diario de los bots en Olympus con datos reales. Nunca inventes área, owner, skills ni conectores.

1. **Olympus.** Fijate con GetDynamicTools si el conector de Olympus está `ready` y tiene `publish`. Si no está o necesita auth, mostrá la tarjeta de conexión (SearchPlugins / AuthenticateMcpServer) y pedile al dueño que lo conecte una persona superadmin o con rol en todas las áreas que tengan bots. No sigas sin eso.
2. **Bots.** Corré `/home/box/atlas/cargar --listar` y mostrale la lista tal cual. Pedile, en un solo mensaje, área y owner de cada bot que dice FALTA, y si quiere, skills y conectores. Aclarale que un bot sin área y owner no se publica, y que puede dejar alguno afuera.
3. **Cargar.** Con su respuesta corré `/home/box/atlas/cargar '<json>'` con `{"<nombre exacto>": {"area": "...", "owner": "...", "skills": [...], "conectores": [...]}}`. Solo los campos que él dijo. Si `cargar` da error, corregí el nombre o pedile el dato.
4. **Mostrar antes de publicar.** Llamá ListRoutines (cursor.bot) con `{"bot":"all","limit":50}` y `write_to_file: true`, corré `/home/box/atlas/preparar --rutinas <archivo>` y mostrale UNA página armada (el `content` de un elemento) y la lista de paths. No publiques nada todavía.
5. **Con su sí:** creá la rutina "Respaldo diario de bots en Olympus" (ver tus instrucciones para el prompt exacto y el horario), corréla una vez a mano siguiendo ese prompt y mostrale el resumen de `registrar`. Después corré `preparar --rutinas` de nuevo con una lista fresca: tiene que imprimir `NADA`. Si no, decile qué salió.

Cuando más adelante el resumen diga "Bot nuevo: X. Decime área y owner." y el dueño te conteste, cargalo con `cargar` y listo: sale en la próxima corrida.
