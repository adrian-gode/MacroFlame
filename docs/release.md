# Release für den Play Store

## Einmalig: Upload-Schlüssel erzeugen

Der Upload-Schlüssel beweist Google, dass ein neues App-Bundle von dir kommt.
**Er gehört nicht ins Git-Repository** (`key.properties`, `*.jks` stehen in
`android/.gitignore`).

1. Einen Ordner außerhalb des Repos anlegen, z. B. `E:\Keys\MacroFlame`.
2. In PowerShell den Schlüssel erzeugen. `keytool` fragt nach einem Passwort
   und ein paar Angaben (Name usw. sind frei wählbar):

   ```powershell
   & "E:\AndroidStudio\jbr\bin\keytool.exe" -genkeypair -v -keystore "E:\Keys\MacroFlame\upload-keystore.jks" -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```

3. Die Datei `android/key.properties` anlegen (gleiches Passwort zweimal,
   wenn `keytool` nicht nach einem eigenen Schlüssel-Passwort gefragt hat):

   ```properties
   storeFile=E:\\Keys\\MacroFlame\\upload-keystore.jks
   storePassword=<dein Passwort>
   keyAlias=upload
   keyPassword=<dein Passwort>
   ```

4. **Sichern:** `upload-keystore.jks` und das Passwort zusätzlich an einem
   zweiten Ort aufbewahren (z. B. Passwort-Manager + verschlüsselter
   Cloud-Speicher). Geht der Upload-Schlüssel verloren, kann Google ihn über
   „Play App Signing“ zurücksetzen, das dauert aber einige Tage.

## Jedes Release

1. Version in `pubspec.yaml` erhöhen: `version: <Name>+<Code>`, z. B.
   `0.1.1+2`. Der Code (Zahl nach dem `+`) muss bei **jedem** Upload größer
   werden.
2. Tests: `flutter test` und `flutter analyze`
3. Bauen:

   ```powershell
   flutter build appbundle --release
   ```

   Ergebnis: `build/app/outputs/bundle/release/app-release.aab`
4. In der Play Console unter *Testen → Interner Test* ein neues Release
   anlegen und die `.aab` hochladen.

## Wichtig beim Umstieg von der Entwicklerversion

Die per USB installierte Entwicklerversion ist mit einem anderen Schlüssel
signiert als die Version aus dem Play Store. Android kann sie deshalb nicht
einfach überschreiben:

1. In der App: **Profil → Backup erstellen** und die Datei sichern
2. Entwicklerversion deinstallieren
3. MacroFlame aus dem Play Store installieren
4. **Profil → Backup wiederherstellen**
