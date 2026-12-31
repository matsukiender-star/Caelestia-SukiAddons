<div align="center">

# Caelestia-SukiAddons

**opencode, Antigravity y Codex dentro del asistente de [Caelestia KDE](https://github.com/caelestia-kde/caelestia), con los mismos controles que ya tenía Claude Code.**

![Licencia](https://img.shields.io/badge/licencia-GPL--3.0-b69df8) ![Caelestia](https://img.shields.io/badge/Caelestia-3.0.0-b69df8)

[Qué agrega](#qué-agrega) · [Instalar](#instalar) · [Configurar cada agente](#configurar-cada-agente) · [Cómo funciona](#cómo-funciona) · [Problemas comunes](#problemas-comunes)

<img src="imagenes/asistente.png" alt="Antigravity contestando en la barra lateral de Caelestia" width="420">

</div>

Caelestia ya podía platicar con Claude Code desde la barra lateral: elegir modelo, permisos y carpeta. Aquí eso mismo
funciona con otros agentes de terminal. Usan la sesión que ya iniciaste en cada uno, así que no hay que poner llaves de
API. Son parches: se ponen y se quitan con un comando.

> Proyecto de la comunidad, no oficial. Si algo falla con esto puesto, repórtalo aquí y no en Caelestia.

## Qué agrega

### Tus agentes en un solo lugar

<img src="imagenes/agentes.png" alt="Menú con Claude Code, opencode, Antigravity y Codex" width="380" align="right">

Cambias de agente desde el menú de arriba. Cada uno trae su propia lista de modelos, recuerda la conversación y muestra
las herramientas que va usando.

| Agente | Comando |
| --- | --- |
| Claude Code (ya venía en Caelestia) | `claude` |
| opencode | `opencode` |
| Antigravity | `agy` |
| Codex | `codex` |

<br clear="right">

### Botón Automático y modos

<img src="imagenes/modos.png" alt="Menú de modos de permisos" width="380" align="right">

Los agentes nuevos empiezan en **Read-only** (solo lectura). El botón **Automático** los deja trabajar sin preguntar, y
el menú tiene los modos intermedios:

| Modo | Qué puede hacer |
| --- | --- |
| Read-only | Leer archivos y buscar en internet |
| Plan | Lo mismo, y te contesta con un plan |
| Aceptar ediciones | También editar archivos, sin correr comandos |
| Automático | Editar, correr comandos y usar tus herramientas MCP |
| Omitir | Todo, sin ningún filtro |

El modo se guarda por chat y por agente. Un chat nuevo hereda el del chat donde estabas. No todos los agentes tienen
todos los modos: opencode no tiene Omitir y Codex no tiene Aceptar ediciones.

<br clear="right">

### Uso y límites

<img src="imagenes/uso.png" alt="Panel con los límites por semana y por cinco horas" width="380" align="right">

El círculo muestra cuánto llevas. Al darle clic ves el contexto de la conversación, lo que te queda de cada límite y
cuándo se reinicia. Cada agente enseña solo los datos que su programa entrega.

<br clear="right">

### Los dos modelos del Orchestrator

<img src="imagenes/orquestador.png" alt="Selectores de planificador y ejecutor" width="380" align="right">

En Antigravity, el modo Orchestrator usa dos modelos por turnos: uno planea y otro ejecuta. Al elegirlo aparecen dos
menús para escoger cada uno.

<br clear="right">

### Listas que no cortan el texto

<img src="imagenes/desvanecido.png" alt="El chat se desvanece arriba y abajo" width="380" align="right">

Al desplazarte, el texto se desvanece arriba y abajo en vez de cortarse de golpe. Se nota en el chat, el historial y las
listas de Ajustes. Es un parche aparte, por si solo quieres esto.

<br clear="right">

### El botón «Nuevo chat» completo

En español, los botones de abajo del historial no cabían y «Nuevo chat» quedaba cortado por el borde. Ahora se reparten
el espacio. También es un parche aparte.

## Instalar

### 1. Revisa que tengas lo necesario

- Caelestia KDE 3.0.0 instalada en tu carpeta de usuario con su instalador, no con un paquete del sistema.
- `git` y `patch`.
- Para los agentes, también `ninja`, `cmake` y `readelf`, y la carpeta `shell/build` que deja el instalador de Caelestia.

Con esto lo compruebas. Si no sale ningún «falta», sigue:

```bash
for p in git patch ninja cmake readelf; do command -v $p >/dev/null || echo "falta $p"; done
[ -d ~/.config/quickshell/caelestia/modules ] || echo "falta Caelestia en tu carpeta de usuario"
[ -f ~/.local/src/caelestia-kde/shell/build/build.ninja ] || echo "falta la compilación de Caelestia"
```

### 2. Baja el repositorio

```bash
git clone https://github.com/matsukiender-star/Caelestia-SukiAddons.git
cd Caelestia-SukiAddons
```

### 3. Instala

```bash
./instalar.sh                      # todo
./instalar.sh asistente-ia         # solo los agentes
./instalar.sh desvanecido-listas   # solo el desvanecido, no compila nada
./instalar.sh boton-nuevo-chat     # solo el botón, no compila nada
```

Los agentes compilan una librería de Caelestia y tardan más o menos un minuto. Al final Caelestia se reinicia sola.

### 4. Enciende tus agentes

Abre **Ajustes > IA** en Caelestia y activa los que uses. Después ábrelos en la barra lateral, en **Asistente IA**.

### Si tus carpetas son otras

| Variable | Valor normal |
| --- | --- |
| `CAELESTIA_SHELL_DIR` | `~/.config/quickshell/caelestia` |
| `CAELESTIA_SRC` | `~/.local/src/caelestia-kde` |
| `CAELESTIA_LIB` | `~/.local/lib/qt6/qml/Caelestia/lib/libcaelestia-config.so` |
| `JOBS` | `2` (procesos al compilar) |

```bash
CAELESTIA_SRC=~/codigo/caelestia ./instalar.sh
```

## Configurar cada agente

Instala el que quieras e inicia sesión una vez en la terminal. Caelestia usa esa misma sesión.

| Agente | Instalación | Iniciar sesión | Comprobar |
| --- | --- | --- | --- |
| opencode | [opencode.ai](https://opencode.ai) | `opencode auth login` | `opencode models` |
| Antigravity | [antigravity.google](https://antigravity.google) | `agy` | `agy models` |
| Codex | [Codex CLI](https://github.com/openai/codex) | `codex login` | `codex login status` |

- **Modelo:** «default» es el que tengas configurado en ese programa.
- **Carpeta:** el botón de la carpeta decide dónde trabaja el agente. Escoge la de tu proyecto antes de usar Automático.
- **Herramientas MCP:** se configuran en cada agente. En Automático las puede usar; en Read-only no.

### Antes de prender Automático

- **opencode** hace todo lo que tu configuración no prohíba. Nadie revisa los comandos antes.
- **Antigravity** corre con `--dangerously-skip-permissions`: edita y ejecuta sin preguntarte.
- **Codex** se queda dentro de la carpeta elegida: usa su propio modo `workspace-write`.
- Lo que escribes se manda al proveedor que tenga configurado cada agente.

## Actualizar

Cuando actualizas Caelestia, sus archivos reemplazan a los parches. Vuelve a ponerlos:

```bash
cd Caelestia-SukiAddons
git pull && ./instalar.sh
```

Si dice que un parche no cuadra, Caelestia cambió esa parte. Tu instalación queda como estaba; abre un issue con tu
versión.

## Quitar

```bash
./instalar.sh --quitar                # todo
./instalar.sh --quitar asistente-ia   # solo uno
```

## Cómo funciona

**El asistente.** Cada mensaje abre el programa del agente en segundo plano, con tu modelo y tu modo. `cliagents.js`
traduce lo que contesta al formato de Claude Code, y el panel lo dibuja con lo que Caelestia ya tenía.

```text
tu mensaje > opencode, agy o codex > cliagents.js > asistente de Caelestia
```

**Los permisos.** La barra no tiene ventana para aprobar cada acción. Por eso el modo Read-only le pasa reglas al propio
agente, y es él quien bloquea la escritura, los comandos y los MCP.

**El instalador.**

1. Copia los archivos de Caelestia a una carpeta temporal y ensaya ahí los parches.
2. Si algo no cuadra, se detiene sin tocar tu instalación.
3. Compila la librería si hace falta.
4. Guarda un respaldo en `~/.local/share/caelestia-sukiaddons`.
5. Copia los cambios y reinicia Caelestia.

## Problemas comunes

| Qué pasa | Qué hacer |
| --- | --- |
| No aparece el agente | Actívalo en **Ajustes > IA** |
| Dice que no encuentra el programa | Pruébalo en una terminal. Se busca en tu `PATH`, `~/.local/bin` y `~/.opencode/bin` |
| Dice que no hay sesión | Inicia sesión en la terminal y vuelve a intentar |
| opencode se queda pensando | Revisa `sysctl fs.inotify.max_user_instances`. Con 128 se puede trabar: súbelo a 1024 |
| «no hay compilación previa» | Indica dónde está el código de Caelestia con `CAELESTIA_SRC` |
| El parche no cuadra | Revisa que uses la 3.0.0 o abre un issue con tu versión |

## Qué hay en el repositorio

| Carpeta | Contenido |
| --- | --- |
| `parches/` | Los dos parches |
| `instalar.sh` | Pone y quita los parches |
| `complementos/cli-agents/` | opencode y Antigravity como plugin. Requiere el cambio propuesto en [caelestia#1731](https://github.com/caelestia-kde/caelestia/pull/1731) |
| `pruebas/` | Prueba del instalador en carpetas temporales |
| [AGENTS.md](AGENTS.md) | Instrucciones para agentes de IA que instalen o modifiquen esto |

## Licencia

GPL-3.0, igual que Caelestia. El origen de cada parte está en [PROVENANCE.md](PROVENANCE.md). Gracias a la gente de
[Caelestia KDE](https://github.com/caelestia-kde/caelestia), que hizo la base de todo esto.
