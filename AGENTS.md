# Instrucciones para agentes

Para el agente de IA que vaya a instalar, actualizar o modificar este repositorio.

## Instalar en la computadora de alguien

1. Lee el README y corre la comprobación del paso 1 de «Instalar».
2. Avisa antes de instalar: se modifica Caelestia y se reinicia el panel.
3. Usa `./instalar.sh`. No apliques los parches a mano ni uses `sudo`.
4. Si dice que un parche no cuadra, detente y muestra el mensaje. No lo fuerces.
5. No prendas Automático ni cambies permisos de los agentes por tu cuenta. Eso lo decide la persona.
6. No leas ni copies las credenciales de `opencode`, `agy` o `codex`. Cada quien inicia su sesión.

## Rehacer un parche cuando cambia Caelestia

1. En un clon de `caelestia-kde`, crea una rama desde la versión nueva.
2. Aplica el parche con `git apply --3way parches/<nombre>.patch` y resuelve los conflictos.
3. Genera el parche con `git diff <versión> -- shell`, solo con sus archivos. `boton-nuevo-chat` y `desvanecido-listas`
   comparten `HistoryPane.qml` en partes distintas: cada uno lleva solo la suya y se aplica sin el otro.
4. Corre `pruebas/probar.sh <clon> <versión>`.
5. Pruébalo en el panel: contesta, recuerda la conversación y en Read-only no puede escribir.
6. Actualiza la versión en `README.md` y el commit en `PROVENANCE.md`.

## Reglas del código

- Archivos de menos de 400 líneas. Los `.patch` no cuentan.
- Sin dependencias nuevas. Lo más simple que funcione.
- Código y comentarios en inglés; documentación y mensajes en español.
- Los comandos van como arreglo, nunca como texto concatenado.
- Un agente nuevo empieza en solo lectura, con reglas que aplique su propio programa.
- No digas que algo funciona si no lo probaste.
- Sin rutas personales, correos, llaves ni capturas con datos privados.
