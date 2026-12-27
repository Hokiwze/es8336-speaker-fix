#!/usr/bin/env bash
# Watcher audio untuk kartu ES8336 (SOF): menjaga mixer tetap menyala dan
# memilih profil Speaker/Headphones sesuai status jack.
set -u
export LC_ALL=C

# AUTO_PROFILE=0 untuk mematikan pergantian profil otomatis
AUTO_PROFILE="${AUTO_PROFILE:-1}"

log() { echo "es8336: $*"; }

alsa_card() {
    awk 'tolower($0) ~ /es[sx]*83[0-9][0-9]/ && $1 ~ /^[0-9]+$/ {print $1; exit}' \
        "${ASOUND_CARDS:-/proc/asound/cards}"
}

pa_card() {
    pactl list short cards 2>/dev/null | awk 'tolower($2) ~ /es[sx]*83/ {print $2; exit}'
}

# Blok "pactl list cards" milik satu kartu
card_info() {
    pactl list cards | awk -v n="$1" '/^Card #/ {on=0} $1=="Name:" {on=($2==n)} on'
}

# Nama profil HiFi yang memuat output tertentu (Speaker atau Headphones)
profile_for() {
    card_info "$1" | sed -n 's/^[[:space:]]*\(HiFi ([^)]*)\): .*/\1/p' | grep -w "$2" | sed "/Mic/s/^/0 /;t;s/^/1 /" | sort -s -k1,1 | head -n1 | cut -c3-
}

jack_state() {
    local line
    line=$(card_info "$1" | grep -m1 '\[Out\] Headphones:')
    case "$line" in
        *"not available"*) echo Speaker ;;
        *", available)"*)  echo Headphones ;;
        *)                 echo Speaker ;;  # status tidak diketahui
    esac
}

mixer() { amixer -q -c "$CARD" cset name="$1" "$2" >/dev/null 2>&1; }

fix_mixer() {
    if [ "$OUTPUT" = Headphones ]; then
        mixer "Speaker Switch" on
    else
        mixer "Speaker Switch" on
    fi
    mixer "Left Headphone Mixer Left DAC Switch" on
    mixer "Right Headphone Mixer Right DAC Switch" on
}

use_output() {
    local card="$1" out="$2" profile sink current
    profile=$(profile_for "$card" "$out")
    [ -n "$profile" ] || { log "profil $out tidak ditemukan"; return 1; }

    current=$(pactl get-default-sink 2>/dev/null)
    pactl set-card-profile "$card" "$profile" || return 1

    # Jangan rebut default dari perangkat lain (Bluetooth, USB, HDMI eksternal)
    case "$current" in
        ""|auto_null|*[Ee][Ss]*83*) ;;
        *) return 0 ;;
    esac

    for _ in 1 2 3 4 5 6 7 8 9 10; do
        sink=$(pactl list short sinks | awk -v o="__${out}__sink" \
            'tolower($2) ~ /es[sx]*83/ && index($2, o) {print $2; exit}')
        [ -n "$sink" ] && break
        sleep 0.5
    done
    [ -n "$sink" ] || { log "sink $out tidak muncul"; return 1; }
    pactl set-default-sink "$sink" && log "output: $out"
}

update() {
    local card wanted
    if [ "$AUTO_PROFILE" = 1 ]; then
        card=$(pa_card)
        if [ -n "$card" ]; then
            wanted=$(jack_state "$card")
            # Hanya bertindak saat status jack berubah, pilihan manual dihormati
            if [ "$wanted" != "$OUTPUT" ] && use_output "$card" "$wanted"; then
                OUTPUT="$wanted"
            fi
        fi
    fi
    fix_mixer
}

main() {
    # Tunggu kartu suara dan server audio siap (maksimal 30 detik)
    for _ in $(seq 30); do
        CARD=$(alsa_card)
        [ -n "$CARD" ] && [ -n "$(pa_card)" ] && break
        sleep 1
    done
    [ -n "${CARD:-}" ] || { log "kartu ES8336 tidak ditemukan"; exit 1; }

    OUTPUT=""
    mixer "Headphone Mixer Volume" 9,9
    update

    stdbuf -oL alsactl monitor "hw:$CARD" | while read -r _; do
        while read -r -t 1 _; do :; done  # gabungkan event beruntun
        update
    done
}

main "$@"
