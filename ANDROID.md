# Cheese Engine para Android

Basado en el código de PC (whenkenas/Cheese-Engine, commit 368242a).

## Compilar el APK
1. Sube TODO el contenido de esta carpeta (incluida `.github`) a un repositorio tuyo de GitHub.
   Lo más fácil es con GitHub Desktop. Los assets (unos 800 MB) los descarga el propio workflow
   desde el repositorio original; si creas tu carpeta `assets/`, tus archivos tienen prioridad.
2. Pestaña **Actions** > **Android APK** > **Run workflow**.
3. Al terminar, descarga el APK desde los *Artifacts* de la ejecución.

## Instalar mods
Abre el juego una vez y copia tus mods en
`Android/data/com.cheeseengine.android/files/mods/` (desde el PC por USB es lo más fácil).

## Controles
- Partida: 4 carriles táctiles y pausa arriba a la derecha.
- Menús: cruceta, A (aceptar), B (volver), R (reiniciar), SPACE, CTRL y TAB.
- El botón "atrás" de Android vuelve o pausa.

## Diferencias con PC
- Sin Discord, color de ventana, gamemode ni visualizador de audio (ABot).
- Los editores no están adaptados a pantalla táctil.

`key.keystore` (clave `cheeseengine`) está incluida para que puedas actualizar el juego sin
desinstalarlo. No la uses para publicar en tiendas.
