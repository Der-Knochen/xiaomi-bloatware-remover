#!/usr/bin/env bash
set -Eeuo pipefail

readonly USER_ID=0
readonly SCRIPT_NAME=${0##*/}
LOG_FILE="./xiaomi_bloatware_$(date +%Y%m%d_%H%M%S).log"
readonly LOG_FILE

# Bewusst konservative Liste: keine Telefonie-, Launcher-, Security-, System-UI-
# oder Update-Pakete. Je nach MIUI/HyperOS-Version sind nicht alle vorhanden.
PACKAGES=(
  com.miui.analytics
  com.miui.msa.global
  com.miui.systemadsolution
  com.xiaomi.mipicks
  com.xiaomi.glgm
  com.mi.globalbrowser
  com.android.browser
  com.miui.player
  com.miui.videoplayer
  com.miui.yellowpage
  com.miui.bugreport
  com.miui.hybrid
  com.miui.hybrid.accessory
  com.xiaomi.joyose
  com.xiaomi.payment
  com.miui.android.fashiongallery
  com.miui.vsimcore
  com.facebook.appmanager
  com.facebook.services
  com.facebook.system
  com.amazon.appmanager
  com.amazon.mShop.android.shopping
  com.amazon.mshop.android.shopping
  com.zhiliaoapp.musically
  com.ss.android.ugc.trill
  com.netflix.partner.activation
  com.netflix.mediaclient
  com.linkedin.android
)

usage() {
  cat <<EOF
Verwendung:
  ./$SCRIPT_NAME             Pakete anzeigen und nach Bestätigung entfernen
  ./$SCRIPT_NAME --dry-run   Nur vorhandene Pakete anzeigen
  ./$SCRIPT_NAME --yes       Ohne Rückfrage entfernen
  ./$SCRIPT_NAME --restore   Pakete für User $USER_ID wiederherstellen
  ./$SCRIPT_NAME --help      Diese Hilfe anzeigen

"Entfernen" bedeutet: adb shell pm uninstall --user $USER_ID. Die APK bleibt
in der Systempartition und kann mit --restore meist wieder aktiviert werden.
EOF
}

die() {
  printf 'Fehler: %s\n' "$*" >&2
  exit 1
}

command -v adb >/dev/null 2>&1 || die "ADB wurde nicht gefunden. Bitte Android Platform Tools installieren."

mode=remove
assume_yes=false
case "${1:-}" in
  "") ;;
  --dry-run) mode=dry-run ;;
  --yes) assume_yes=true ;;
  --restore) mode=restore ;;
  --help|-h) usage; exit 0 ;;
  *) usage >&2; exit 2 ;;
esac

mapfile -t devices < <(adb devices | awk 'NR > 1 && $2 == "device" {print $1}')
if ((${#devices[@]} != 1)); then
  die "Genau ein entsperrtes und autorisiertes ADB-Gerät erforderlich (gefunden: ${#devices[@]})."
fi
readonly DEVICE=${devices[0]}

manufacturer=$(adb -s "$DEVICE" shell getprop ro.product.manufacturer | tr -d '\r')
model=$(adb -s "$DEVICE" shell getprop ro.product.model | tr -d '\r')
printf 'Gerät: %s (%s, Seriennummer %s)\n' "$model" "$manufacturer" "$DEVICE"

if [[ ${manufacturer,,} != *xiaomi* && ${manufacturer,,} != *redmi* && ${manufacturer,,} != *poco* ]]; then
  die "Das erkannte Gerät stammt laut System nicht von Xiaomi/Redmi/POCO."
fi

package_exists() {
  adb -s "$DEVICE" shell cmd package list packages --user "$USER_ID" "$1" 2>/dev/null \
    | tr -d '\r' | grep -Fxq "package:$1"
}

all_packages_exist() {
  adb -s "$DEVICE" shell cmd package list packages -u "$1" 2>/dev/null \
    | tr -d '\r' | grep -Fxq "package:$1"
}

if [[ $mode == restore ]]; then
  printf 'Wiederherstellung für User %s wird gestartet.\n' "$USER_ID" | tee -a "$LOG_FILE"
  for package in "${PACKAGES[@]}"; do
    if all_packages_exist "$package"; then
      printf 'RESTORE %-45s ' "$package" | tee -a "$LOG_FILE"
      adb -s "$DEVICE" shell cmd package install-existing --user "$USER_ID" "$package" 2>&1 | tee -a "$LOG_FILE"
    fi
  done
  printf 'Fertig. Protokoll: %s\n' "$LOG_FILE"
  exit 0
fi

present=()
for package in "${PACKAGES[@]}"; do
  package_exists "$package" && present+=("$package")
done

if ((${#present[@]} == 0)); then
  printf 'Keines der gelisteten Pakete ist für User %s installiert.\n' "$USER_ID"
  exit 0
fi

printf '\nGefundene Pakete (%d):\n' "${#present[@]}"
printf '  %s\n' "${present[@]}"

if [[ $mode == dry-run ]]; then
  printf '\nDry-run: Es wurden keine Änderungen vorgenommen.\n'
  exit 0
fi

if [[ $assume_yes != true ]]; then
  printf '\nDiese Pakete werden nur für User %s deinstalliert. Fortfahren? [j/N] ' "$USER_ID"
  read -r answer
  [[ $answer == [jJyY] || $answer == [jJyY][aAeE][sS] ]] || die "Abgebrochen; keine Änderungen vorgenommen."
fi

success=0
failed=0
for package in "${present[@]}"; do
  printf 'REMOVE  %-45s ' "$package" | tee -a "$LOG_FILE"
  if adb -s "$DEVICE" shell pm uninstall --user "$USER_ID" "$package" 2>&1 | tee -a "$LOG_FILE" | grep -q '^Success'; then
    ((success += 1))
  else
    ((failed += 1))
  fi
done

printf '\nFertig: %d erfolgreich, %d fehlgeschlagen. Protokoll: %s\n' "$success" "$failed" "$LOG_FILE"
((failed == 0))
