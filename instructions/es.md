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

1. En la app de Claude, andá a **Customize > Connectors > Add > Custom connector**.
2. Completá:
   - Nombre: `Olympus`. Si vas a conectar más de una empresa, poné el nombre de cada una, por
     ejemplo `Olympus Pied Piper`.
   - URL: `https://mcp.olympus-ai.xyz/mcp`
   - Autenticación: **No sign-in**.
3. Agregá un header:
   - Nombre: `Authorization`
   - Valor: `Bearer ` (con un espacio al final) y, pegada a continuación, tu clave.
4. Tocá **Save** y después **Connect**.
5. En los permisos de las herramientas, dejá en **Allow** las que leen (Search brain, Read item,
   List items, Item history) y el resto en **Ask**, porque esas cambian cosas en el cerebro.
6. Abrí un chat nuevo y hacé tu pregunta. Claude usa el cerebro solo cuando es sobre la empresa;
   si querés, escribí `@Olympus` para pedírselo, pero no hace falta.

Para otra empresa, repetí estos pasos con la clave de esa empresa.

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
citar de qué página del cerebro sale (algo como `clientes/agro-sur.md`).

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
