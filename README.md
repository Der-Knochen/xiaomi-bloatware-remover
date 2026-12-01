# Xiaomi Bloatware Remover

Ein konservatives ADB-Shell-Skript zum Entfernen von Xiaomi-Werbe- und
Tracking-Apps unter MIUI/HyperOS – ohne Root. Die Deinstallation gilt nur für
**User 0**; die APK bleibt auf der Systempartition erhalten.

## Enthalten

- Xiaomi Analytics, MSA und Werbedienste
- Mi Browser, Music, Video, Picks und einige optionale Xiaomi-Dienste
- vorinstallierte Facebook-, Amazon-, TikTok-, Netflix- und LinkedIn-Pakete
- Geräte- und Paketprüfung, Bestätigung, Protokoll und Wiederherstellung

Die Paketliste ist absichtlich konservativ und enthält keine Launcher-,
Security-Center-, System-UI-, Telefonie- oder Update-Komponenten. Dennoch kann
das Entfernen einzelner Pakete je nach Gerätemodell und Firmware Funktionen
beeinflussen. Vor dem Ausführen die Liste `PACKAGES` prüfen und anpassen.

## Voraussetzungen

1. Android Platform Tools (`adb`) installieren.
2. Am Telefon Entwickleroptionen und USB-Debugging aktivieren.
3. Telefon per USB verbinden, entsperren und den RSA-Dialog bestätigen.
4. Wichtige Daten sichern.

## Nutzung

```bash
chmod +x xiaomi_bloatware_remove.sh
./xiaomi_bloatware_remove.sh --dry-run
./xiaomi_bloatware_remove.sh
```

Der Dry-run zeigt nur die tatsächlich vorhandenen Pakete. Ohne Option fragt das
Skript vor der Änderung nochmals nach. Für automatisierte Ausführung existiert
`--yes`.

Wiederherstellung:

```bash
./xiaomi_bloatware_remove.sh --restore
```

Das nutzt `cmd package install-existing` und funktioniert für Pakete, deren APK
noch in der Systempartition vorhanden ist. Ein Werksreset stellt die
Systempakete ebenfalls wieder her, löscht aber alle Benutzerdaten.

### Wallpaper unter HyperOS reparieren

Falls nach einem früheren, aggressiveren Debloat-Vorgang Hintergrundbilder
schwarz bleiben oder sich nicht mehr setzen lassen:

```bash
adb shell pm install-existing --user 0 com.android.wallpaper.livepicker
adb shell pm install-existing --user 0 com.android.wallpapercropper
adb shell pm install-existing --user 0 com.miui.miwallpaper
```

Diese Pakete stehen nicht in der Entfernungsliste dieses Projekts.

## Hinweise

- Manche Apps können nach OTA-Updates zurückkehren.
- Paketnamen unterscheiden sich zwischen Regionen, MIUI- und HyperOS-Versionen.
- Das Skript verarbeitet nur ein einziges, autorisiertes Xiaomi/Redmi/POCO-Gerät.
- Das Skript ist ohne Gewähr; die Paketliste vorab passend zum Gerät prüfen.

## Weiterführende Referenz

Die Profilaufteilung und Reparaturhinweise des Projekts
[debloat-hyperos-adb](https://github.com/matthieu-pierson/debloat-hyperos-adb)
wurden zum Gegenprüfen verwendet. Dessen aggressive Liste wurde nicht
übernommen, da sie gerätefremde und funktionskritische Pakete enthält.
