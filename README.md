# LightsaberCrit

World of Warcraft addon that plays lightsaber-inspired sounds on melee events (e.g., swings, crits, procs).
Supports WoW Forever (Camelot), Classic Era, Classic Anniversary/BCC, MoP, and Retail.

## Install

- Copy the folder `LightsaberCrit` into your WoW `Interface/AddOns/` directory.
  - Example (macOS): `/Applications/World of Warcraft/_classic_era_/Interface/AddOns/LightsaberCrit`
- Restart the game and enable the addon from the AddOns menu.

## Files

- `LightsaberCrit.toc` – Addon manifest (loads the Lua and sound assets)
- `LightsaberCrit_Compat.lua` – Compatibility helpers (timers, item/spec APIs, combat log)
- `LightsaberCrit_Profiles.lua` – Profile management (class/spec/role/manual)
- `LightsaberCrit_Sounds.lua` – Sound playback and SFX mute logic
- `LightsaberCrit_UI.lua` – Options UI and minimap icon
- `LightsaberCrit.lua` – Core addon logic and events
- `sounds/` – Sound assets used by the addon (`.ogg`)

## Usage

- Enable the addon in-game from the AddOns menu.
- Open options via Interface Options -> AddOns -> LightsaberCrit, `/lsaber config`, or the minimap icon.
- Play and enjoy the saber vibes on eligible events.

## Development

- Edit `LightsaberCrit_*.lua` modules and assets under `sounds/`.
- Typical structure for a simple addon. No external libraries required.
- If `LibDataBroker-1.1` and `LibDBIcon-1.0` are present, the minimap icon uses them.
- If `LibSharedMedia-3.0` is present, you can select custom sounds in the config.
- The config includes an audio-channel selector (`Master`, `SFX`, `Music`, `Ambience`, `Dialog`, or `Talking Head`) for addon playback.
- The config includes a sound-delay slider from `0` to `1` second in `0.05`-second steps.
- Combat sound scope can be set per profile: only your character, all combat events received in the local combat log, or disabled. `nearby` follows the range/events exposed by the client; the addon cannot measure an exact yard distance. Manual sound tests remain available in every mode.
- Profiles: you can auto-select by class/spec/role or set a manual profile in the config.
- Deployment: run `scripts/deploy.sh` to update every detected WoW flavor (`_classic_beta_`, `_classic_era_`, `_forever_`, etc.). Use `WOW_ADDONS_DIR` for one explicit folder or `WOW_ADDONS_DIRS` for multiple colon-separated folders.
- Husky pre-push hook: `npm install` then `git push` will auto-run deploy (hook at `.husky/pre-push`).
- No-node fallback: `git config core.hooksPath githooks` to use the simple pre-push hook.
- CurseForge CI: set the `CF_API_KEY` secret in GitHub Actions (workflow uploads on push).

## Notes

- Built and tested for WoW Classic Era; WoW Forever support targets Interface 16001.
- Contributions and suggestions are welcome.

---

# Español

Addon para World of Warcraft que reproduce sonidos estilo sable de luz en eventos de combate (p. ej., golpes, críticos, procs).
Soporta WoW Forever (Camelot), Classic Era, Classic Anniversary/BCC, MoP y Retail.

## Instalación

- Copia la carpeta `LightsaberCrit` dentro de `Interface/AddOns/` de tu WoW.
  - Ejemplo (macOS): `/Applications/World of Warcraft/_classic_era_/Interface/AddOns/LightsaberCrit`
- Reinicia el juego y activa el addon en el menú AddOns.

## Archivos

- `LightsaberCrit.toc` – Manifiesto del addon
- `LightsaberCrit_Compat.lua` – Helpers de compatibilidad (timers, APIs de objetos/especialización y combat log)
- `LightsaberCrit_Profiles.lua` – Perfiles (clase/especializacion/rol/manual)
- `LightsaberCrit_Sounds.lua` – Sonidos y mute de SFX
- `LightsaberCrit_UI.lua` – UI de opciones e icono del minimapa
- `LightsaberCrit.lua` – Logica principal y eventos
- `sounds/` – Archivos de sonido (`.ogg`)

## Uso

- Activa el addon dentro del juego desde el menú AddOns.
- Abre la configuracion en Interface Options -> AddOns -> LightsaberCrit, `/lsaber config`, o el icono del minimapa.
- Juega y disfruta los sonidos en los eventos correspondientes.

## Desarrollo

- Edita los modulos `LightsaberCrit_*.lua` y los sonidos en `sounds/`.
- No requiere librerías externas.
- Si `LibDataBroker-1.1` y `LibDBIcon-1.0` están presentes, el icono del minimapa usa esas librerías.
- Si `LibSharedMedia-3.0` está presente, puedes elegir sonidos personalizados en la configuracion.
- La configuración permite elegir el canal de audio (`Master`, `SFX`, `Music`, `Ambience`, `Dialog` o `Talking Head`) de la reproducción.
- La configuración incluye un slider de retardo de `0` a `1` segundo, en pasos de `0,05` segundos.
- El alcance de los sonidos de combate se puede elegir por perfil: solo tu personaje, todos los eventos recibidos por el combat log local o desactivado. `nearby` respeta el rango/eventos que expone el cliente; el addon no puede medir una distancia exacta en yardas. Las pruebas manuales siguen disponibles en cualquier modo.
- Perfiles: puedes auto-seleccionar por clase/especializacion/rol o usar un perfil manual en la configuracion.
- Deployment: ejecuta `scripts/deploy.sh` para actualizar todas las versiones WoW detectadas (`_classic_beta_`, `_classic_era_`, `_forever_`, etc.). Usa `WOW_ADDONS_DIR` para una carpeta concreta o `WOW_ADDONS_DIRS` para varias carpetas separadas por `:`.
- Hook pre-push con Husky: `npm install` y luego `git push` ejecuta el deploy (hook en `.husky/pre-push`).
- Alternativa sin Node: `git config core.hooksPath githooks` para usar el pre-push simple.
- CI en CurseForge: define el secreto `CF_API_KEY` en GitHub Actions (sube en cada push).



## Changelog
- release: version 2.0.1
- change: sound selector rebuilt as a dedicated button with a searchable popup
- add: sound picker shows the current sound and supports Preview and Use default
- fix: selecting a sound now makes it the current sound for the selected event
- fix: each event type keeps its own sound selection
- release: version 2.0.0
- add: combat sound scope per profile: player, nearby local combat log events, or disabled
- change: nearby combat sounds do not mute another player's native SFX
- fix: cap combat delay and mute timing against the fastest equipped attack speed
- add: configurable sound delay from 0 to 1 second, persisted per profile
- add: selectable audio channel for addon sounds, persisted per profile
- add: WoW Forever/Camelot compatibility (Interface 16001, modern APIs, internal combat events)
- fix: use WoW-compatible OGG sound assets
- change: resolve CurseForge versions from Interface with fallback
- change: resolve CurseForge versions by version type instead of exact patch
- fix: fallback to nearest CurseForge game version if exact match is missing
- fix: ensure CurseForge API token is sent for CI uploads
- fix: upload to CurseForge via API with custom packaging
- change: use GitHub Actions secret for CurseForge API key
- add: CurseForge deploy workflow on push
- add: husky pre-push deploy hook
- add: deployment script and pre-push hook
- add: scrollable sound list menu for LSM entries
- change: config UI labels in English
- fix: adjust profile controls spacing in config window
- add: profile system with auto selection and manual override
- add: LibSharedMedia sound selection per sound type
- add: combat-only toggle and sound volume slider
- add: sound test dropdown in config
- refactor: split addon logic into modules
- add: multi-client .toc interface tags (Classic Era/BCC/MoP/Retail)
- add: LDB/DBIcon minimap icon integration with manual fallback
- fix: timer and combat log fallbacks for older clients
- fix: avoid PlaySound hooks and mute SFX via CVar to prevent logout taint
