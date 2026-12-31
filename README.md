# Caelestia-SukiAddons

Parches y complementos de Suki para [Caelestia KDE](https://github.com/caelestia-kde/caelestia). No es un proyecto
oficial de Caelestia: si algo falla con esto puesto, repórtalo aquí y no allá.

## Qué trae

| Parche | Qué hace | Compila |
| --- | --- | --- |
| `desvanecido-listas` | Las listas se desvanecen arriba y abajo al desplazarlas, en vez de cortar el texto. | No |
| `asistente-ia` | Agrega opencode, Antigravity (`agy`) y Codex al asistente de la barra lateral. | Sí, solo la librería de configuración |

Con `asistente-ia` también tienes:

- Un círculo con el uso del contexto y los límites de cada agente.
- Un botón Automático y los modos de permisos de cada agente.
- Selectores de planificador y ejecutor para el Orchestrator de `agy`.
- Un arreglo para que los selectores de modelo y permisos muestren lo que elegiste.

En `complementos/cli-agents` está la versión en plugin de opencode y `agy`. **Todavía no sirve**: necesita que
Caelestia permita a los plugins agregar agentes, y ese cambio aún no existe en el proyecto oficial. El instalador no
la toca.

## Versiones

Los parches se aplican sin ajustes sobre Caelestia 3.0.0 y sobre la rama `dev` del 30-12-2026 (`19e9af9f`). La versión
en uso es la 3.0.0.

## Instalar

Necesitas la instalación normal en tu carpeta de usuario (no la de paquetes del sistema), con `git` y `patch`. Para
`asistente-ia` también `ninja`, `cmake`, `readelf` y la carpeta `shell/build` que deja el instalador de Caelestia.

```bash
./instalar.sh                      # todos
./instalar.sh desvanecido-listas   # solo uno
```

Primero ensaya en una copia. Si un parche no cuadra, se detiene sin cambiar tu instalación. Antes de escribir guarda un
respaldo en `~/.local/share/caelestia-sukiaddons` y al final reinicia Caelestia.

Luego enciende los agentes en los ajustes de IA de Caelestia. Cada uno debe estar instalado y con sesión iniciada desde
la terminal.

Si tus rutas son otras:

| Variable | Valor normal |
| --- | --- |
| `CAELESTIA_SHELL_DIR` | `~/.config/quickshell/caelestia` |
| `CAELESTIA_SRC` | `~/.local/src/caelestia-kde` |
| `CAELESTIA_LIB` | `~/.local/lib/qt6/qml/Caelestia/lib/libcaelestia-config.so` |
| `JOBS` | `2` (procesos al compilar) |

## Quitar

```bash
./instalar.sh --quitar
./instalar.sh --quitar asistente-ia
```

## Después de actualizar Caelestia

La actualización borra los parches. Baja la última versión de este repositorio y vuelve a instalar:

```bash
git pull && ./instalar.sh
```

Si dice que un parche no cuadra, Caelestia cambió esa parte y hay que esperar un parche nuevo. Abre un issue con tu
versión. Los demás puedes ponerlos por nombre.

## Antes de usarlo

- **Codex no se ha probado.** Está incluido, pero nadie lo ha usado de verdad todavía.
- **opencode en Automático no tiene revisor.** Hace todo lo que tu configuración no prohíba y puede usar los MCP que
  tengas configurados.
- **`agy` en Automático usa `--dangerously-skip-permissions`.** Edita archivos y corre comandos sin preguntarte.
- **opencode puede trabarse** si `fs.inotify.max_user_instances` está en 128. Revísalo con
  `sysctl fs.inotify.max_user_instances` y súbelo si hace falta.
- Lo que escribes se manda al proveedor que tenga configurado cada agente.

## Pruebas

```bash
pruebas/probar.sh <clon de caelestia-kde> [rama o etiqueta]
```

Usa carpetas temporales. No compila ni reinicia nada: revisa que los parches se pongan y se quiten bien, no cómo se ven.

## Licencia

GPL-3.0, igual que Caelestia. Origen de cada parte en [PROVENANCE.md](PROVENANCE.md).
