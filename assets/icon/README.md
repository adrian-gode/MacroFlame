# App-Icon (MacroFlame)

Rote Flamme mit ausgesparter Gabel auf cremefarbenem Hintergrund.

| Datei | Zweck |
|---|---|
| `build_icon.py` | Erzeugt die SVGs; Farben und Formen stehen dort |
| `icon.svg` / `icon.png` | Vollständiges Icon: iOS, ältere Android-Versionen, Play Store |
| `icon_foreground.svg` / `icon_foreground.png` | Vordergrund des adaptiven Android-Icons (Android 8+), Hintergrundfarbe `#FFF3E8` kommt aus `pubspec.yaml` |

## Ändern

1. `build_icon.py` anpassen und ausführen: `python build_icon.py`
2. SVGs als 1024 × 1024 PNG rendern, z. B. mit Edge im Headless-Modus:

   ```powershell
   & "C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --headless=new --disable-gpu --default-background-color=00000000 --window-size=1024,1024 --screenshot=icon.png "file:///<voller Pfad>/icon.svg"
   ```

   (genauso für `icon_foreground`)
3. Im Projektordner: `dart run flutter_launcher_icons`
