# Cómo conectar Claude al cerebro de tu empresa

Olympus es el cerebro de tu empresa: clientes, productos, procesos y políticas en un solo lugar.
Esta guía conecta tu Claude a ese cerebro para que le puedas preguntar cosas de la empresa.
Lleva unos 5 minutos y no hace falta saber programar. Para saber más de Olympus, entrá a
[olympus-ai.xyz](https://olympus-ai.xyz).

[English version](en.md)

## Antes de empezar

- **Tu clave de Olympus.** Te la da el admin de Olympus de tu empresa. Empieza con `olk_`.
  Es personal: no la compartas, no la mandes por chat y no la pegues en ningún documento.
- **La app de Claude** instalada en tu computadora: [claude.ai/download](https://claude.ai/download).

## ¿Dónde vas a usar Olympus?

| Si usás Claude para… | Seguí |
|---|---|
| Chatear (preguntar, redactar, resumir) | **Opción A: el chat de Claude** |
| La pestaña **Code** de la app de Claude | **Opción B: el instalador** |

Si no sabés cuál, empezá por la A.

## Opción A: el chat de Claude

1. En la app de Claude, andá a **Customize > Connectors**, tocá **+ Add** y elegí **Add custom
   connector**.
2. En la URL, pegá `https://mcp.olympus-ai.xyz/mcp` y tocá **Continue**.
3. En el nombre, poné `Olympus`. Si vas a conectar más de una empresa, poné el nombre de cada una,
   por ejemplo `Olympus Pied Piper`.
4. En **Sign-in method**, elegí **API key**:
   - Pegá tu clave.
   - En **Send as**, elegí **Authorization: Bearer**.
5. Tocá **Add**.
6. Entrá al conector **Olympus**, pestaña **Permissions**. Poné en **Always allow** las
   herramientas que leen (Search brain, Read item, List items, Item history) y dejá el resto en
   **Needs approval**, porque esas cambian cosas en el cerebro.
7. Abrí un chat nuevo. Con el botón **+** (abajo a la izquierda) entrá a **Connectors** y
   revisá que **Olympus** esté prendido. Después hacé tu pregunta: Claude usa el cerebro cuando es
   sobre la empresa.

Si en vez de **Sign-in method** ves **Authentication**, elegí **No sign in** y, en **Request
headers**, agregá uno con nombre `Authorization` y valor `Bearer ` (con un espacio) seguido de tu
clave.

Para otra empresa, repetí estos pasos con la clave de esa empresa.

**Si Claude te pide aprobar cada vez que lee el cerebro** ("Your organization requires your
approval"), es una regla de la cuenta de Claude de tu empresa. Podés tocar **Allow once**: esas
herramientas sólo leen. Para que no lo pida más, el admin de Claude de tu empresa entra a
**Organization settings > Connectors > Olympus**, pestaña **Tools**, y pone las que leen en
**Always allow**.

## Opción B: el instalador (pestaña Code)

### 1. Bajá el instalador

Descargá el zip de este repositorio que te pasaron y descomprimilo (doble clic sobre el zip).

Solo vas a abrir el instalador de tu sistema. La carpeta `instructions` tiene esta guía: si hacés
doble clic en `es.md` y la Mac dice que no hay una aplicación para abrirlo, es normal; abrilo con
clic derecho > **Abrir con > TextEdit**, o seguí leyendo acá.

### 2. Abrilo

**En Mac:**

1. Fijate tu versión en la manzana de arriba a la izquierda > **Acerca de esta Mac**. Necesita
   **macOS 15 o más nuevo**. Si tenés una anterior, actualizá macOS o usá la **Opción A**: con
   una versión anterior el instalador abre, pero falla con "Falta jq".
2. Doble clic en **Instalar Olympus (Mac).command**.
3. La primera vez, la Mac lo bloquea con un aviso de que no puede verificar al desarrollador o
   que el archivo puede tener malware. Es normal: el instalador no está firmado por Apple. Tocá
   **OK** o **Listo** (no **Trasladar a la papelera**) y:
   1. Abrí **Ajustes del Sistema > Privacidad y seguridad**.
   2. Bajá hasta el final y tocá **Abrir igualmente** al lado de "Instalar Olympus (Mac).command".
   3. Confirmá con tu contraseña de la Mac. Si vuelve a preguntar, tocá **Abrir**.

**En Windows:** doble clic en **Instalar Olympus (Windows).bat**.

Si aparece "Windows protegió tu PC", tocá **Más información** y después **Ejecutar de todas formas**.
Si te ofrece instalar **Git para Windows**, aceptá: Claude lo necesita para conectarse a Olympus.

### 3. Completá los dos datos

- **Nombre de la empresa:** como quieras llamarla, por ejemplo `Pied Piper`.
- **Tu clave:** pegala entera. No se ve mientras la escribís; es normal.

Si ya tenés empresas guardadas, el instalador te las muestra primero: elegí una y no te pide la clave
(en Windows, dejala vacía). Para una nueva, elegí **Otra empresa…** (en Windows, escribí el nombre).

El instalador revisa que la clave funcione. Si está bien, crea una carpeta **Olympus/Pied Piper** dentro
de tu usuario y abre Claude.

### 4. Abrí la carpeta en Claude

1. En la app de Claude, entrá a la pestaña **Code**.
2. Elegí la carpeta **Olympus/Pied Piper** (la que creó el instalador).
3. La primera vez, Claude hace dos preguntas: si confiás en la carpeta y si aprobás el servidor
   `olympus`. Respondé que sí a las dos.

### 5. Probalo

Preguntale algo de la empresa, por ejemplo: *"¿Qué clientes tenemos?"*. La respuesta tiene que
citar de qué página del cerebro sale (algo como `clientes/acme.md`).

## Si trabajás con más de una empresa

Abrí el instalador otra vez y completá el nombre y la clave de la otra empresa. Cada una queda en
su carpeta (`Olympus/Pied Piper`, `Olympus/Otra`). En Claude, la carpeta que elegís decide con qué
cerebro hablás.

## Si algo no anda

| Pasa esto | Hacé esto |
|---|---|
| "La clave no es válida o fue revocada" | Copiala de nuevo, entera. Si sigue, pedile una nueva al admin. |
| "No se pudo llegar a Olympus" | Revisá tu conexión a internet y probá de nuevo en un rato. |
| Claude dice que el cerebro no está conectado | Cerrá Claude del todo (en Mac, Cmd+Q) y abrilo de nuevo. Revisá que elegiste la carpeta de Olympus en la pestaña Code. |
| Claude responde sin citar páginas del cerebro | Revisá que estás en la carpeta de Olympus y no en otra. |
| Tu clave se filtró o la perdiste | Avisale al admin para que la revoque y te dé una nueva. Después abrí el instalador otra vez con la nueva. |

Si nada de esto lo resuelve, avisale a quien te pasó Olympus.

## Qué hace el cerebro

Esto viene con todo cerebro de Olympus, sin que tengas que configurar nada. La columna de la derecha
dice qué pedirle a Claude para usar cada cosa, o **Automático** si el cerebro lo hace solo. No son
comandos exactos: decilo con tus palabras.

| Qué hace | Cómo lo usás |
|---|---|
| **Todo en un solo lugar.** Clientes, productos, procesos, políticas y personas, en páginas organizadas por área y enlazadas entre sí. Cada dato dice de qué documento sale. | *"¿Qué sabe el cerebro de…?"* · *"¿Qué áreas tiene el cerebro?"* |
| **Cada uno ve lo suyo.** Tu clave dice qué rol tenés en cada área, y Claude sólo ve, y te muestra, lo que tu rol permite. | **Automático.** |
| **Responde citando.** Cada respuesta dice qué página usó. Si algo no está en el cerebro, Claude lo dice en vez de inventarlo. | **Automático.** Si una respuesta no cita nada: *"Buscalo en el cerebro."* |
| **Skills según tu rol.** Recetas paso a paso que armó tu empresa para las tareas que se repiten. Llegan solas según tu rol y Claude las sigue cuando la tarea lo pide. | *"¿Qué skills tengo y para qué sirve cada una?"* |
| **Feedback desde el chat.** Cualquiera puede corregir un dato, completar lo que falta o sumar un documento. Claude te muestra el borrador y no manda nada sin que lo confirmes. | *"Esto está mal, corregilo en el cerebro."* · *"Subí esto al cerebro."* · *"Agregá este documento al cerebro."* |
| **Un agente revisor que lo mantiene al día.** Un agente de Olympus lee el feedback del equipo varias veces por día y actualiza las páginas. Lo que necesita una decisión se lo pasa a un admin. | **Automático.** Si sos admin: *"¿Qué cambios esperan mi aprobación?"* |
| **Una revisión automática.** Busca páginas que se contradicen, datos viejos y huecos, y se los deja anotados al admin. | **Automático.** Si sos admin: *"Buscá en todo el cerebro y pasame todas las inconsistencias que tengo para revisar, no sólo las primeras."* · *"¿Qué feedback mandó el equipo?"* |
| **El historial de cada página.** Nada se borra: cada cambio queda guardado con su versión, quién lo decidió y por qué. | *"¿Qué cambió en esta página y por qué?"* |
| **Aprende del uso.** Registra cómo se usa (qué se buscó y qué no se encontró) para saber qué le falta. No guarda tus conversaciones ni las respuestas de Claude. | **Automático.** |

## Cómo sacarle el jugo al cerebro

Ya conectado, el cerebro es como un compañero que conoce toda la empresa y siempre te dice de
dónde saca lo que dice. Esto es lo que conviene saber para aprovecharlo.

### 1. Preguntale cosas de la empresa

Preguntale como le preguntarías a alguien que lleva años en la empresa. Por ejemplo:

- *"¿Cuál es el proceso para dar de alta un cliente nuevo?"*
- *"¿Quién se encarga de compras y qué necesita que le mande?"*
- *"¿Qué política tenemos para devoluciones?"*
- *"Resumime lo que sabemos de este cliente antes de la reunión de mañana."*
- *"¿Qué cambió en esta política y quién lo decidió?"*

También le podés pedir que trabaje con lo que sabe: *"Con lo que dice el cerebro, respondé este
mail"*, *"Armá el onboarding de una persona nueva de mi área"*.

Lo que ayuda:

- **Sé específico.** Nombrá el cliente, el área o la fecha. Mejor "¿qué le prometimos a este cliente
  en la última propuesta?" que "contame del cliente".
- **Fijate de dónde sale.** Cada respuesta cita la página del cerebro que usó. Si no cita nada,
  respondió de memoria: pedile que lo busque en el cerebro.
- **Si no está, lo dice.** El cerebro no inventa: si algo no está, Claude te lo dice. Eso también
  sirve, porque es un hueco para completar (ver el punto 3).
- **Cada uno ve su parte.** Ves lo que tu rol permite. Si algo que esperabas no aparece, puede
  ser un tema de permisos: consultalo con el admin.
- **Un chat por tema.** Para algo nuevo, abrí un chat nuevo.

### 2. Pedile que te muestre qué puede hacer

Además de las páginas, el cerebro tiene **skills**: recetas paso a paso que armó tu empresa para
las tareas que se repiten, como preparar una reunión, armar una propuesta o redactar un reporte.
Cada rol ve las suyas. Preguntale:

- *"¿Qué skills tengo y para qué sirve cada una?"*
- *"¿Hay alguna skill para preparar una reunión con un cliente?"*

Cuando una skill cubre lo que le pedís, Claude la lee y la sigue sola. No hace falta que la
nombres.

### 3. Mandá feedback cuando algo falta o está mal

El cerebro mejora con lo que el equipo le corrige. Cuando una respuesta está mal, desactualizada
o incompleta, decíselo con tus palabras:

- *"Esto está mal: el responsable ahora es otra persona. Corregilo en el cerebro."*
- *"Subí al cerebro lo que hablamos en esta reunión."* (pegá las notas)
- *"Agregá este documento al cerebro."* (adjuntalo o pegá el texto)

Claude te muestra el borrador antes de mandarlo, y sólo lo manda si decís que sí. Nunca manda
feedback por su cuenta. No aparece en el cerebro al instante: el revisor de Olympus lo lee unas
veces por día y lo aplica, o se lo pasa a un admin para que lo apruebe.

### 4. Si sos admin

Si tu rol es admin (o superadmin), el cerebro te va guardando cosas para revisar: las
inconsistencias que encuentra la revisión automática (páginas que se contradicen, datos viejos,
huecos) y el feedback que manda el equipo. No esperes a que aparezcan; pedíselas:

- *"Buscá en todo el cerebro y pasame todas las inconsistencias que tengo para revisar, no sólo las primeras."*
- *"¿Qué feedback mandó el equipo?"*
- *"¿Qué cambios esperan mi aprobación?"*

Te los muestra numerados y con la evidencia de cada uno. Respondé con tus palabras ("la 2 es así;
la 3 ignorala") y Claude se lo manda al revisor, que actualiza las páginas. Con un rato por semana
alcanza para mantener el cerebro al día.

Cuanto más lo usa el equipo y más lo corrige, mejores son sus respuestas.
