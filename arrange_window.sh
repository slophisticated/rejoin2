#!/data/data/com.termux/files/usr/bin/sh
# Standalone floating window arranger for App Cloner Roblox clones (Termux + root).
#
# Arranges clones in a grid by writing app_cloner_current_window_{left,top,right,bottom}
# into /data/data/<pkg>/shared_prefs/<pkg>_preferences.xml (same grid math and safe
# write rules as rejoin2's managers/window_layout.lua).
#
# Install:
#   curl -sL https://raw.githubusercontent.com/slophisticated/rejoin2/main/install_window.sh | sh
#
# Usage:
#   arrange-window [opsi] [package1 package2 ...]

COLS=0
SLOTS=0
GAP=0
OFFSET_TOP=0
OVERLAP=80
ORIENTATION="landscape"
MANUAL_SIZE=""
PREFIX_FILTER=""
DO_STOP=0
DRY_RUN=0
DO_VERIFY=0
DO_SETUP_DEVICE=0
DO_UNINSTALL=0
OPEN_BROWSER=0
WATCH_BROWSER=0
WATCH_ONLY=0
WATCH_INTERVAL=5
BROWSER_PKG=""
BROWSER_URL="https://www.roblox.com/my/account#!/privacy/VisibilityAndPrivateServers/Visibility"
TOLERANCE=10
SELF_PATH="$0"

ok()   { printf '  [OK] %s\n' "$*"; }
warn() { printf '  [!!] %s\n' "$*"; }
info() { printf '  [--] %s\n' "$*"; }
die()  { printf '  [XX] %s\n' "$*" >&2; exit 1; }

usage() {
    cat <<'EOF'
Pemakaian: arrange-window [opsi] [package1 package2 ...]

Mengatur posisi jendela floating App Cloner (clone Roblox) ke dalam grid.
Tanpa argumen package, semua clone Roblox yang terpasang dideteksi otomatis.

Opsi:
  --stop                 Tutup clone yang masih jalan (kill PID aman, bukan force-stop)
                         lalu atur posisinya
  --slots N              Hitung ukuran grid seolah ada N jendela (mis. --slots 4 untuk
                         ukuran 2x2 meski clone cuma 2, sisanya kosong untuk browser)
  --cols N               Jumlah kolom grid (0 = otomatis, default: 0; mis. --cols 4)
  --gap N                Jarak antar jendela dalam pixel (default: 0)
  --overlap N            Baris atas numpuk ke bawah dalam pixel (0 = grid biasa, default: 80)
  --top N                Jarak kosong di atas layar dalam pixel (default: 0)
  --orientation MODE     landscape (default) atau auto
  --size WxH             Paksa ukuran layar manual, mis. 1280x720
  --prefix PREFIX        Tambahan filter prefix package, mis. com.apengjers.
  --open-browser         Sekalian buka browser dalam mode floating window (freeform)
  --watch-browser        Jaga browser floating tetap terbuka (auto buka ulang kalau ketutup)
  --browser PKG          Package browser spesifik (default: deteksi otomatis)
  --browser-url URL      URL yang dibuka di browser (opsional, otomatis aktifkan --open-browser)
  --preview, --dry-run   Lihat hasil deteksi & koordinat grid tanpa menulis file
  --verify               Cek apakah posisi tersimpan cocok dengan target grid
  --setup-device         Aktifkan freeform, resizable, dan smallest width 600dp
  --uninstall            Hapus arrange-window dari Termux
  -h, --help             Tampilkan bantuan ini

Contoh:
  arrange-window
  arrange-window --stop
  arrange-window --slots 4 --stop --open-browser
  arrange-window --slots 4 --watch-browser
  arrange-window --cols 4 --stop --open-browser
  arrange-window --slots 4 --open-browser --browser-url https://google.com
  arrange-window --preview
  arrange-window --stop com.apengjers.v3 com.apengjers.v4
EOF
}

is_uint() {
    case "$1" in
        ''|*[!0-9]*) return 1 ;;
        *) return 0 ;;
    esac
}

valid_pkg() {
    case "$1" in
        ''|*[!A-Za-z0-9_.]*) return 1 ;;
        [A-Za-z_]*) return 0 ;;
        *) return 1 ;;
    esac
}

# Always detach stdin from /dev/null so Magisk `su` never switches the tty to raw mode.
root() {
    su -c "$1" </dev/null 2>/dev/null
}

root_all() {
    su -c "$1" </dev/null 2>&1
}

# Parse CLI flags; remaining positional args are explicit package names.
PKGS=""
while [ $# -gt 0 ]; do
    case "$1" in
        -h|--help)
            usage
            exit 0
            ;;
        --stop)
            DO_STOP=1
            shift
            ;;
        --preview|--dry-run)
            DRY_RUN=1
            shift
            ;;
        --verify)
            DO_VERIFY=1
            shift
            ;;
        --setup-device)
            DO_SETUP_DEVICE=1
            shift
            ;;
        --uninstall)
            DO_UNINSTALL=1
            shift
            ;;
        --open-browser)
            OPEN_BROWSER=1
            shift
            ;;
        --watch-browser)
            OPEN_BROWSER=1
            WATCH_BROWSER=1
            shift
            ;;
        --watch-only)
            OPEN_BROWSER=1
            WATCH_BROWSER=1
            WATCH_ONLY=1
            shift
            ;;
        --browser)
            [ $# -ge 2 ] || die "--browser butuh nama package (mis. com.android.chrome)"
            valid_pkg "$2" || die "nama package browser tidak valid: $2"
            BROWSER_PKG=$2
            OPEN_BROWSER=1
            shift 2
            ;;
        --browser-url)
            [ $# -ge 2 ] || die "--browser-url butuh URL (mis. https://google.com)"
            case "$2" in
                http://*|https://*) BROWSER_URL=$2 ;;
                *) die "--browser-url harus diawali http:// atau https://" ;;
            esac
            OPEN_BROWSER=1
            shift 2
            ;;
        --slots)
            [ $# -ge 2 ] && is_uint "$2" || die "--slots butuh angka >= 0"
            SLOTS=$2
            shift 2
            ;;
        --cols)
            [ $# -ge 2 ] && is_uint "$2" || die "--cols butuh angka >= 0"
            COLS=$2
            shift 2
            ;;
        --gap)
            [ $# -ge 2 ] && is_uint "$2" || die "--gap butuh angka >= 0"
            GAP=$2
            shift 2
            ;;
        --overlap)
            [ $# -ge 2 ] && is_uint "$2" || die "--overlap butuh angka >= 0"
            OVERLAP=$2
            shift 2
            ;;
        --top|--offset-top)
            [ $# -ge 2 ] && is_uint "$2" || die "--top butuh angka >= 0"
            OFFSET_TOP=$2
            shift 2
            ;;
        --orientation)
            [ $# -ge 2 ] || die "--orientation butuh nilai: landscape atau auto"
            case "$2" in
                landscape|auto) ORIENTATION=$2 ;;
                *) die "--orientation harus 'landscape' atau 'auto'" ;;
            esac
            shift 2
            ;;
        --size)
            [ $# -ge 2 ] || die "--size butuh format WxH (mis. 1280x720)"
            MANUAL_SIZE=$2
            shift 2
            ;;
        --prefix)
            [ $# -ge 2 ] || die "--prefix butuh nilai (mis. com.apengjers.)"
            PREFIX_FILTER=$2
            shift 2
            ;;
        --)
            shift
            while [ $# -gt 0 ]; do
                valid_pkg "$1" || die "nama package tidak valid: $1"
                PKGS="${PKGS}${PKGS:+
}$1"
                shift
            done
            ;;
        -*)
            die "opsi tidak dikenal: $1 (cek: arrange-window --help)"
            ;;
        *)
            valid_pkg "$1" || die "nama package tidak valid: $1"
            PKGS="${PKGS}${PKGS:+
}$1"
            shift
            ;;
    esac
done

if [ "$DO_UNINSTALL" -eq 1 ]; then
    TARGET="${PREFIX:-/data/data/com.termux/files/usr}/bin/arrange-window"
    if [ -f "$TARGET" ]; then
        rm -f "$TARGET" && ok "dihapus: $TARGET" || die "gagal menghapus $TARGET"
    elif [ -f "$SELF_PATH" ]; then
        rm -f "$SELF_PATH" && ok "dihapus: $SELF_PATH" || die "gagal menghapus $SELF_PATH"
    else
        info "arrange-window sudah tidak ada."
    fi
    WATCH_PID_FILE="${HOME:-/data/data/com.termux/files/home}/.arrange-window-watch.pid"
    if [ -f "$WATCH_PID_FILE" ]; then
        old_pid=$(cat "$WATCH_PID_FILE" 2>/dev/null)
        is_uint "$old_pid" && kill "$old_pid" 2>/dev/null && ok "monitor browser dihentikan (PID $old_pid)"
        rm -f "$WATCH_PID_FILE"
    fi
    BOOT_FILE="${HOME:-/data/data/com.termux/files/home}/.termux/boot/start-arrange-window.sh"
    if [ -f "$BOOT_FILE" ]; then
        rm -f "$BOOT_FILE" && ok "dihapus: $BOOT_FILE"
    fi
    rm -f "${HOME:-/data/data/com.termux/files/home}/.arrange-window-boot.log" 2>/dev/null
    exit 0
fi

# Verify root access.
if ! root "id" | grep -q 'uid=0'; then
    die "root belum aktif. Buka Magisk/KernelSU -> Superuser -> izinkan Termux, lalu ulangi."
fi

# Device tweaks for floating windows + lighter/quiet cloud phone (same as device_setup.sh).
setup_device_window() {
    printf '\n== Setting device (animasi, freeform, 600dp, izin background, mode sunyi)\n'
    set_ns() {
        ns=$1; key=$2; want=$3; label=$4
        have=$(root "settings get $ns $key" | tr -d '\r')
        if [ "$have" = "$want" ]; then
            ok "$label (sudah)"
            return
        fi
        root "settings put $ns $key $want" >/dev/null
        have=$(root "settings get $ns $key" | tr -d '\r')
        if [ "$have" = "$want" ]; then
            ok "$label"
        else
            warn "$label gagal di-set (sekarang: ${have:-kosong})"
        fi
    }

    # 1. Animations off
    set_ns global window_animation_scale 0 "animasi jendela mati"
    set_ns global transition_animation_scale 0 "animasi transisi mati"
    set_ns global animator_duration_scale 0 "animasi durasi mati"

    # 2. Developer options (freeform / resizable / external)
    set_ns global development_settings_enabled 1 "Developer options aktif"
    set_ns global force_allow_on_external 1 "Force allow apps on external"
    set_ns global force_resizable_activities 1 "Force activities to be resizable"
    set_ns global enable_freeform_support 1 "Enable freeform windows"
    set_ns global enable_non_resizable_multi_window 1 "Enable non-resizable in multi-window"

    # 3. Termux background permission & battery whitelist
    bg_installed=$(root "pm list packages" | tr -d '\r')
    for bp in com.termux com.termux.boot com.termux.api; do
        printf '%s\n' "$bg_installed" | grep -qx "package:$bp" || continue
        root "cmd appops set $bp RUN_IN_BACKGROUND allow" >/dev/null
        root "cmd appops set $bp RUN_ANY_IN_BACKGROUND allow" >/dev/null
        if root "dumpsys deviceidle whitelist" | grep -q ",$bp,"; then
            ok "$bp boleh jalan di background (sudah)"
        else
            root "dumpsys deviceidle whitelist +$bp" >/dev/null
            if root "dumpsys deviceidle whitelist" | grep -q ",$bp,"; then
                ok "$bp boleh jalan di background"
            else
                warn "$bp gagal dikecualikan dari optimasi baterai"
            fi
        fi
    done

    # 4. Smallest width 600dp
    TARGET_SW=${SMALLEST_WIDTH:-600}
    if ! is_uint "$TARGET_SW" || [ "$TARGET_SW" -lt 320 ] || [ "$TARGET_SW" -gt 1600 ]; then
        TARGET_SW=600
    fi
    SIZE_OUT=$(root "wm size" | tr -d '\r')
    DIM=$(printf '%s\n' "$SIZE_OUT" | grep -i 'override' | grep -oE '[0-9]+x[0-9]+' | head -1)
    [ -z "$DIM" ] && DIM=$(printf '%s\n' "$SIZE_OUT" | grep -oE '[0-9]+x[0-9]+' | head -1)
    DW=${DIM%x*}; DH=${DIM#*x}
    if [ -n "$DIM" ] && is_uint "$DW" && is_uint "$DH"; then
        SHORT=$DW
        [ "$DH" -lt "$DW" ] && SHORT=$DH
        WANT=$(( (SHORT * 160 + TARGET_SW / 2) / TARGET_SW ))
        DENS=$(root "wm density" | tr -d '\r')
        CUR=$(printf '%s\n' "$DENS" | grep -i 'override' | grep -oE '[0-9]+' | tail -1)
        [ -z "$CUR" ] && CUR=$(printf '%s\n' "$DENS" | grep -oE '[0-9]+' | tail -1)
        if [ "$CUR" = "$WANT" ]; then
            ok "Smallest width ${TARGET_SW}dp (density $WANT, sudah)"
        else
            root "wm density $WANT" >/dev/null
            NEW=$(root "wm density" | tr -d '\r' | grep -oE '[0-9]+' | tail -1)
            if [ "$NEW" = "$WANT" ]; then
                ok "Smallest width ${TARGET_SW}dp (density $CUR -> $WANT)"
            else
                warn "density gagal diubah ke $WANT (sekarang: ${NEW:-?})"
            fi
        fi
    else
        warn "ukuran layar tidak terbaca; smallest width dilewati"
    fi

    # 5. Quiet / lighter device (volumes 0, sounds/haptics/heads-up/rotate/location/scans off)
    if root "command -v media" | grep -q media; then
        vtool="media"
    else
        vtool="cmd media_session"
    fi
    for vspec in "3:volume media/game" "2:volume dering" "5:volume notifikasi" "1:volume sistem" "4:volume alarm"; do
        vstream=${vspec%%:*}
        vlabel=${vspec#*:}
        vhave=$(root "$vtool volume --stream $vstream --get" | grep -oE 'volume is [0-9]+' | grep -oE '[0-9]+$')
        if [ "$vhave" = "0" ]; then
            ok "Suara: $vlabel 0 (sudah)"
        else
            root "$vtool volume --stream $vstream --set 0" >/dev/null
            vhave=$(root "$vtool volume --stream $vstream --get" | grep -oE 'volume is [0-9]+' | grep -oE '[0-9]+$')
            if [ "$vhave" = "0" ]; then
                ok "Suara: $vlabel 0"
            else
                warn "Suara: $vlabel 0 belum berhasil (sekarang: ${vhave:-tidak terbaca}); lanjut"
            fi
        fi
    done

    set_ns system sound_effects_enabled 0 "suara sentuh mati"
    set_ns system haptic_feedback_enabled 0 "getar sentuh mati"
    set_ns system lockscreen_sounds_enabled 0 "suara kunci layar mati"
    set_ns system dtmf_tone 0 "nada tombol dial mati"
    set_ns global charging_sounds_enabled 0 "suara charging mati"
    set_ns global heads_up_notifications_enabled 0 "notif pop-up (heads-up) mati"
    set_ns system accelerometer_rotation 0 "auto-rotate mati"
    set_ns system user_rotation 1 "orientasi layar kunci landscape"
    set_ns secure location_mode 0 "lokasi mati"
    set_ns global wifi_scan_always_enabled 0 "scan Wi-Fi di background mati"
    set_ns global ble_scan_always_enabled 0 "scan Bluetooth di background mati"

    info "Reboot sekali supaya freeform & resizable aktif."
}

if [ "$DO_SETUP_DEVICE" -eq 1 ]; then
    setup_device_window
    if [ -z "$PKGS" ] && [ "$DO_VERIFY" -eq 0 ] && [ "$DRY_RUN" -eq 0 ] && [ "$DO_STOP" -eq 0 ]; then
        exit 0
    fi
fi

# Detect screen size (same priority as WindowLayout screenSize).
detect_screen() {
    a=""; b=""
    if [ -n "$MANUAL_SIZE" ]; then
        a=${MANUAL_SIZE%x*}
        b=${MANUAL_SIZE#*x}
        if ! is_uint "$a" || ! is_uint "$b" || [ "$a" -le 0 ] || [ "$b" -le 0 ]; then
            die "format --size tidak valid: $MANUAL_SIZE (contoh: 1280x720)"
        fi
    else
        out=$(root "dumpsys window displays" | tr -d '\r')
        dim=$(printf '%s\n' "$out" | grep -oE 'cur=[0-9]+x[0-9]+' | head -1)
        dim=${dim#cur=}
        if [ -z "$dim" ]; then
            out=$(root "wm size" | tr -d '\r')
            dim=$(printf '%s\n' "$out" | grep -i 'override' | grep -oE '[0-9]+x[0-9]+' | head -1)
            [ -z "$dim" ] && dim=$(printf '%s\n' "$out" | grep -oE '[0-9]+x[0-9]+' | head -1)
        fi
        a=${dim%x*}
        b=${dim#*x}
    fi
    if ! is_uint "$a" || ! is_uint "$b" || [ "$a" -le 0 ] || [ "$b" -le 0 ]; then
        die "ukuran layar tidak terbaca (coba pakai --size 1280x720)"
    fi
    if [ "$ORIENTATION" != "auto" ] && [ "$a" -lt "$b" ]; then
        SW=$b; SH=$a
    else
        SW=$a; SH=$b
    fi
}

# Detect installed Roblox clones (same probes as managers/clone_scan.lua).
detect_clones() {
    installed=$(
        {
            root "pm list packages"
            root "cmd package list packages"
        } | tr -d '\r' | sed -n 's/^package://p' | sort -u
    )
    [ -n "$installed" ] || die "gagal membaca daftar package (pm list packages kosong)"

    # 1) Package names containing "roblox"
    cand=$(printf '%s\n' "$installed" | grep -i 'roblox')

    # 2) Optional explicit prefix filter
    if [ -n "$PREFIX_FILTER" ]; then
        pref_hits=$(printf '%s\n' "$installed" | awk -v p="$PREFIX_FILTER" '
            BEGIN { p = tolower(p) }
            index(tolower($0), p) == 1 { print }
        ')
        cand="${cand}
${pref_hits}"
    fi

    # 3) Bulk launcher activities containing "roblox" (finds renamed clones like com.apengjers.v3).
    # Try `cmd package query-activities` (Android 11+) and `dumpsys package r` (works on Android 10).
    acts=$(
        {
            root "cmd package query-activities --brief -a android.intent.action.MAIN -c android.intent.category.LAUNCHER"
            root "dumpsys package r"
        } | tr -d '\r'
    )
    if [ -n "$acts" ]; then
        act_pkgs=$(printf '%s\n' "$acts" | awk '
            {
                for (i = 1; i <= NF; i++) {
                    if (index($i, "/") > 1) {
                        split($i, a, "/")
                        gsub(/^[^A-Za-z0-9_.]+/, "", a[1])
                        if (index(tolower(a[2]), "roblox") > 0) print a[1]
                    }
                }
            }
        ' | sort -u)
        if [ -n "$act_pkgs" ]; then
            # Intersect with installed packages
            act_valid=$(printf '%s\n' "$act_pkgs" | while IFS= read -r p; do
                [ -z "$p" ] && continue
                printf '%s\n' "$installed" | grep -qx "$p" && printf '%s\n' "$p"
            done)
            cand="${cand}
${act_valid}"
        fi
    fi

    # 4) Fallback: resolve third-party packages individually (fast because -3 only lists user apps)
    PKGS=$(printf '%s\n' "$cand" | awk '/^[A-Za-z_][A-Za-z0-9_.]*$/' | sort -u)
    if [ -z "$PKGS" ]; then
        third_party=$(root "pm list packages -3" | tr -d '\r' | sed -n 's/^package://p' | sort -u)
        if [ -n "$third_party" ]; then
            tp_hits=$(printf '%s\n' "$third_party" | while IFS= read -r p; do
                [ -z "$p" ] && continue
                comp=$(root "cmd package resolve-activity --brief '$p'" | tr -d '\r' | tail -1)
                case "$(printf '%s' "$comp" | tr 'A-Z' 'a-z')" in
                    *roblox*) printf '%s\n' "$p" ;;
                esac
            done)
            PKGS=$(printf '%s\n' "$tp_hits" | awk '/^[A-Za-z_][A-Za-z0-9_.]*$/' | sort -u)
        fi
    fi
}

# Exact main-process check via /proc/<pid>/cmdline (immune to ps 15-char truncation).
is_running() {
    pkg=$1
    res=$(root "for d in /proc/[0-9]*; do
        c=\$(tr '\\000' '\\n' < \"\$d/cmdline\" 2>/dev/null | sed -n 1p)
        if [ \"\$c\" = '$pkg' ]; then echo RUNNING; break; fi
    done")
    [ "$res" = "RUNNING" ]
}

# Check whether a package has a window on screen via `dumpsys window windows`.
# Returns: 0 = window present, 1 = confirmed no window, 2 = dump unreadable (do not guess).
has_window() {
    pkg=$1
    dump=$(root "dumpsys window windows" | tr -d '\r')
    case "$dump" in
        *"Window{"*) ;;
        *) return 2 ;;
    esac
    if printf '%s\n' "$dump" | awk -v pkg="$pkg" '
        /Window\{/ && !/^[[:space:]]*m[A-Za-z0-9_]*=/ {
            idx = index($0, " " pkg)
            if (idx > 0) {
                before = substr($0, 1, idx - 1)
                after = substr($0, idx + length(pkg) + 1, 1)
                if (before ~ / u[0-9]+$/ && (after == "/" || after == "}" || after == " " || after == "")) {
                    found = 1
                    exit 0
                }
            }
        }
        END { exit(found ? 0 : 1) }
    '; then
        return 0
    fi
    return 1
}

# Bring a running browser window back to front without killing its process (keeps tabs).
focus_browser() {
    pkg=$1
    out=$(root_all "am start -a android.intent.action.MAIN -c android.intent.category.LAUNCHER -p '$pkg' -f 0x200000")
    if ! printf '%s\n' "$out" | grep -Eiq 'Error:|Exception|Failure|Activity not started|unable to resolve'; then
        return 0
    fi
    out=$(root_all "monkey -p '$pkg' -c android.intent.category.LAUNCHER 1")
    if printf '%s\n' "$out" | grep -q 'Events injected'; then
        return 0
    fi
    case "$pkg" in
        *via*)
            out=$(root_all "am start -n '$pkg/mark.via.Shell' -f 0x200000")
            if ! printf '%s\n' "$out" | grep -Eiq 'Error:|Exception|Failure|Activity not started|unable to resolve'; then
                return 0
            fi
            ;;
    esac
    return 1
}

# Stop only the target clone's processes via PID kill (never `am force-stop`).
stop_clone() {
    pkg=$1
    out=$(root_all "
pkg='$pkg'
for attempt in 1 2 3 4; do
    found=0
    for d in /proc/[0-9]*; do
        pid=\${d#/proc/}
        case \"\$pid\" in ''|*[!0-9]*) continue ;; esac
        c=\$(tr '\\000' '\\n' < \"\$d/cmdline\" 2>/dev/null | sed -n 1p)
        case \"\$c\" in
            \"\$pkg\"|\"\$pkg\":*)
                found=1
                [ \"\$attempt\" -lt 4 ] && kill -9 \"\$pid\" 2>/dev/null
                ;;
        esac
    done
    [ \"\$found\" -eq 0 ] && { echo STOPPED; exit 0; }
    [ \"\$attempt\" -lt 4 ] && sleep 1
done
exit 1
")
    [ "$out" = "STOPPED" ]
}

# Read current window bounds from prefs XML. Outputs "L T R B" or empty.
read_bounds() {
    pkg=$1
    file="/data/data/$pkg/shared_prefs/${pkg}_preferences.xml"
    xml=$(root "cat '$file'")
    [ -n "$xml" ] || return 1
    l=$(printf '%s\n' "$xml" | sed -n 's/.*<int name="app_cloner_current_window_left" value="\(-\{0,1\}[0-9][0-9]*\)".*/\1/p' | head -1)
    t=$(printf '%s\n' "$xml" | sed -n 's/.*<int name="app_cloner_current_window_top" value="\(-\{0,1\}[0-9][0-9]*\)".*/\1/p' | head -1)
    r=$(printf '%s\n' "$xml" | sed -n 's/.*<int name="app_cloner_current_window_right" value="\(-\{0,1\}[0-9][0-9]*\)".*/\1/p' | head -1)
    b=$(printf '%s\n' "$xml" | sed -n 's/.*<int name="app_cloner_current_window_bottom" value="\(-\{0,1\}[0-9][0-9]*\)".*/\1/p' | head -1)
    [ -n "$l" ] && [ -n "$t" ] && [ -n "$r" ] && [ -n "$b" ] || return 1
    printf '%s %s %s %s\n' "$l" "$t" "$r" "$b"
}

abs_diff_ok() {
    d=$(( $1 - $2 ))
    [ "$d" -lt 0 ] && d=$(( -d ))
    [ "$d" -le "$TOLERANCE" ]
}

same_bounds() {
    abs_diff_ok "$1" "$5" && abs_diff_ok "$2" "$6" && abs_diff_ok "$3" "$7" && abs_diff_ok "$4" "$8"
}

# Write bounds into prefs XML (and .bak if present) while preserving inode/owner/SELinux.
write_bounds() {
    pkg=$1; bl=$2; bt=$3; br=$4; bb=$5
    file="/data/data/$pkg/shared_prefs/${pkg}_preferences.xml"
    tmp="/data/local/tmp/rejoin_window_${pkg}.xml"
    entries="<int name=\"app_cloner_current_window_left\" value=\"$bl\" /><int name=\"app_cloner_current_window_top\" value=\"$bt\" /><int name=\"app_cloner_current_window_right\" value=\"$br\" /><int name=\"app_cloner_current_window_bottom\" value=\"$bb\" />"

    out=$(root_all "
f='$file'
t='$tmp'
d='/data/data/$pkg'
sp=\"\$d/shared_prefs\"
if [ ! -f \"\$f\" ]; then
    [ -d \"\$d\" ] || exit 3
    own=\$(stat -c '%u:%g' \"\$d\") || exit 6
    ctx=\$(ls -Zd \"\$d\" 2>/dev/null | awk '{print \$1}')
    if [ ! -d \"\$sp\" ]; then
        mkdir \"\$sp\" && chown \"\$own\" \"\$sp\" && chmod 771 \"\$sp\" || exit 6
    fi
    printf '%s\\n%s\\n%s\\n' \"<?xml version='1.0' encoding='utf-8' standalone='yes' ?>\" '<map>' '</map>' > \"\$f\" || exit 6
    chown \"\$own\" \"\$f\" && chmod 660 \"\$f\" || exit 6
    case \"\$ctx\" in *:*) chcon \"\$ctx\" \"\$sp\" \"\$f\" 2>/dev/null ;; esac
    echo CREATED
fi
edit() {
    sed \
        -e 's#<int name=\"app_cloner_current_window_left\" value=\"[^\"]*\" */>##g' \
        -e 's#<int name=\"app_cloner_current_window_top\" value=\"[^\"]*\" */>##g' \
        -e 's#<int name=\"app_cloner_current_window_right\" value=\"[^\"]*\" */>##g' \
        -e 's#<int name=\"app_cloner_current_window_bottom\" value=\"[^\"]*\" */>##g' \
        -e 's#</map>#$entries</map>#' \
        -e '/^[[:space:]]*\$/d' \
        \"\$1\" > \"\$t\" || return 4
    grep -q 'app_cloner_current_window_left' \"\$t\" || { rm -f \"\$t\"; return 5; }
    cat \"\$t\" > \"\$1\"
    rc=\$?
    rm -f \"\$t\"
    return \$rc
}
edit \"\$f\" || exit \$?
if [ -f \"\$f.bak\" ]; then
    edit \"\$f.bak\" || exit \$?
fi
exit 0
")
    rc=$?
    WRITE_OUT=$out
    return $rc
}

# Position label (same as WindowLayout.positionLabel).
pos_label() {
    row=$1; col=$2; rows=$3; cols=$4
    if [ "$rows" -le 2 ] && [ "$cols" -le 2 ]; then
        v=""; h=""
        if [ "$rows" -eq 2 ]; then
            [ "$row" -eq 0 ] && v="atas" || v="bawah"
        fi
        if [ "$cols" -eq 2 ]; then
            [ "$col" -eq 0 ] && h="kiri" || h="kanan"
        fi
        if [ -n "$h" ] && [ -n "$v" ]; then
            printf '%s %s' "$h" "$v"
        elif [ -n "$h" ]; then
            printf '%s' "$h"
        elif [ -n "$v" ]; then
            printf '%s' "$v"
        else
            printf 'penuh'
        fi
    else
        printf 'baris %d kolom %d' $((row + 1)) $((col + 1))
    fi
}

# Detect an installed browser package (App Cloner Via clones like mark.via.gq first,
# then default handler, then common browsers).
detect_browser() {
    if [ -n "$BROWSER_PKG" ]; then
        return 0
    fi
    inst=$(
        {
            root "pm list packages"
            root "cmd package list packages"
        } | tr -d '\r' | sed -n 's/^package://p' | sort -u
    )

    # 1) Prioritize Via / App Cloner Via clones (e.g. mark.via.gq, mark.via.gp, mark.via)
    for b in mark.via.gq mark.via.gp mark.via; do
        if printf '%s\n' "$inst" | grep -qx "$b"; then
            BROWSER_PKG=$b
            return 0
        fi
    done
    # Any other renamed Via clone (activity contains mark.via)
    via_act=$(root "cmd package query-activities --brief -a android.intent.action.MAIN -c android.intent.category.LAUNCHER" | tr -d '\r' | awk '
        {
            for (i = 1; i <= NF; i++) {
                if (index($i, "/") > 1) {
                    split($i, a, "/")
                    if (index(tolower(a[2]), "mark.via") > 0) {
                        print a[1]
                        exit
                    }
                }
            }
        }
    ')
    if [ -n "$via_act" ] && valid_pkg "$via_act" && printf '%s\n' "$inst" | grep -qx "$via_act"; then
        BROWSER_PKG=$via_act
        return 0
    fi

    # 2) Default Android browser handler
    res=$(root "cmd package resolve-activity --brief -a android.intent.action.VIEW -d https://example.com" | tr -d '\r')
    cand=$(printf '%s\n' "$res" | awk '
        {
            for (i = 1; i <= NF; i++) {
                if (index($i, "/") > 1) {
                    split($i, a, "/")
                    if (a[1] != "android" && a[1] != "com.android.internal.app") {
                        print a[1]
                        exit
                    }
                }
            }
        }
    ')
    if [ -n "$cand" ] && valid_pkg "$cand"; then
        BROWSER_PKG=$cand
        return 0
    fi

    # 3) Common browsers fallback
    for b in com.android.chrome com.kiwibrowser.browser com.brave.browser \
             org.mozilla.firefox com.opera.browser com.opera.mini.native \
             com.microsoft.emmx com.android.browser org.chromium.webview_shell; do
        if printf '%s\n' "$inst" | grep -qx "$b"; then
            BROWSER_PKG=$b
            return 0
        fi
    done
    return 1
}

# Check whether a package is an App Cloner build (stores floating bounds in shared_prefs).
is_app_cloner_pkg() {
    pkg=$1
    case "$pkg" in
        mark.via.gq) return 0 ;;
    esac
    # Check if App Cloner provider or prefs exist for this package
    dump=$(root "dumpsys package '$pkg'" | tr -d '\r')
    if printf '%s\n' "$dump" | grep -q 'com\.applisto\.appcloner'; then
        return 0
    fi
    return 1
}

# Open browser in floating mode. For App Cloner browsers (e.g. Via mark.via.gq), write
# app_cloner_current_window_* into its shared_prefs and launch normally so App Cloner
# opens the floating window at the exact grid slot. For standard browsers, use Android
# freeform mode (--windowingMode 5) + best-effort task resize.
open_browser_floating() {
    bl=$1; bt=$2; br=$3; bb=$4; blabel=$5
    if ! detect_browser; then
        warn "Browser tidak terdeteksi otomatis. Tentukan manual: --browser <package>"
        return 1
    fi

    cloner_browser=0
    if is_app_cloner_pkg "$BROWSER_PKG"; then
        cloner_browser=1
    fi

    if [ "$DRY_RUN" -eq 1 ]; then
        if [ "$cloner_browser" -eq 1 ]; then
            info "Browser App Cloner: $BROWSER_PKG ($blabel) -> left=$bl top=$bt right=$br bottom=$bb${BROWSER_URL:+ [$BROWSER_URL]}"
        else
            info "Browser floating: $BROWSER_PKG ($blabel) -> left=$bl top=$bt right=$br bottom=$bb${BROWSER_URL:+ [$BROWSER_URL]}"
        fi
        return 0
    fi

    if [ "$cloner_browser" -eq 1 ]; then
        if is_running "$BROWSER_PKG"; then
            if ! stop_clone "$BROWSER_PKG"; then
                warn "Browser $BROWSER_PKG masih jalan dan gagal ditutup; lanjut buka tanpa ubah posisi"
            fi
        fi
        if ! is_running "$BROWSER_PKG"; then
            if write_bounds "$BROWSER_PKG" "$bl" "$bt" "$br" "$bb"; then
                ok "Posisi browser diatur: $BROWSER_PKG ($blabel -> $bl,$bt,$br,$bb)"
            else
                warn "Gagal menulis posisi App Cloner untuk $BROWSER_PKG (tetap dibuka)"
            fi
        fi

        if [ -n "$BROWSER_URL" ]; then
            safe_url=$(printf '%s' "$BROWSER_URL" | sed "s/'/'\\\\''/g")
            out=$(root_all "am start -a android.intent.action.VIEW -d '$safe_url' -p '$BROWSER_PKG'")
            if ! printf '%s\n' "$out" | grep -Eiq 'Error:|Exception|Failure|Activity not started|unable to resolve'; then
                ok "Browser App Cloner dibuka: $BROWSER_PKG [$BROWSER_URL]"
                return 0
            fi
            case "$BROWSER_PKG" in
                *via*)
                    out=$(root_all "am start -a android.intent.action.VIEW -d '$safe_url' -n '$BROWSER_PKG/mark.via.Shell'")
                    if ! printf '%s\n' "$out" | grep -Eiq 'Error:|Exception|Failure|Activity not started|unable to resolve'; then
                        ok "Browser App Cloner dibuka: $BROWSER_PKG (mark.via.Shell) [$BROWSER_URL]"
                        return 0
                    fi
                    ;;
            esac
        fi

        # 1) Try standard MAIN/LAUNCHER intent
        out=$(root_all "am start -a android.intent.action.MAIN -c android.intent.category.LAUNCHER -p '$BROWSER_PKG'")
        if ! printf '%s\n' "$out" | grep -Eiq 'Error:|Exception|Failure|Activity not started|unable to resolve'; then
            ok "Browser App Cloner dibuka: $BROWSER_PKG"
            return 0
        fi

        # 2) Fallback: monkey launcher (works reliably for App Cloner packages)
        out=$(root_all "monkey -p '$BROWSER_PKG' -c android.intent.category.LAUNCHER 1")
        if printf '%s\n' "$out" | grep -q 'Events injected'; then
            ok "Browser App Cloner dibuka: $BROWSER_PKG"
            return 0
        fi

        # 3) Fallback: resolve launchable component and start explicitly
        comp=$(root "cmd package resolve-activity --brief '$BROWSER_PKG'" | tr -d '\r' | awk '/\//{c=$0} END{print c}')
        if [ -n "$comp" ]; then
            out=$(root_all "am start -n '$comp'")
            if ! printf '%s\n' "$out" | grep -Eiq 'Error:|Exception|Failure|Activity not started|unable to resolve'; then
                ok "Browser App Cloner dibuka: $BROWSER_PKG ($comp)"
                return 0
            fi
        fi

        # 4) Fallback for Via clones: explicit mark.via.Shell activity
        case "$BROWSER_PKG" in
            *via*)
                out=$(root_all "am start -n '$BROWSER_PKG/mark.via.Shell'")
                if ! printf '%s\n' "$out" | grep -Eiq 'Error:|Exception|Failure|Activity not started|unable to resolve'; then
                    ok "Browser App Cloner dibuka: $BROWSER_PKG (mark.via.Shell)"
                    return 0
                fi
                ;;
        esac

        warn "Gagal membuka browser $BROWSER_PKG: $out"
        return 1
    fi

    if [ -n "$BROWSER_URL" ]; then
        safe_url=$(printf '%s' "$BROWSER_URL" | sed "s/'/'\\\\''/g")
        cmd="am start --windowingMode 5 -a android.intent.action.VIEW -d '$safe_url' -p '$BROWSER_PKG'"
        fallback="am start -a android.intent.action.VIEW -d '$safe_url' -p '$BROWSER_PKG'"
    else
        cmd="am start --windowingMode 5 -a android.intent.action.MAIN -c android.intent.category.LAUNCHER -p '$BROWSER_PKG'"
        fallback="am start -a android.intent.action.MAIN -c android.intent.category.LAUNCHER -p '$BROWSER_PKG'"
    fi

    out=$(root_all "$cmd")
    mode_note="freeform"
    if printf '%s\n' "$out" | grep -Eiq 'Unknown option|Error:|Exception|Failure'; then
        out=$(root_all "$fallback")
        mode_note="normal (ROM tidak dukung --windowingMode 5)"
        if printf '%s\n' "$out" | grep -Eiq 'Error:|Exception|Failure'; then
            warn "Gagal membuka browser $BROWSER_PKG: $out"
            return 1
        fi
    fi

    # Best-effort: snap the newly opened freeform task to the target grid slot.
    if [ "$mode_note" = "freeform" ] && [ -n "$bl" ]; then
        sleep 1
        tid=$(root "am stack list" | tr -d '\r' | awk -v pkg="$BROWSER_PKG" '
            index($0, pkg) > 0 && /taskId=[0-9]+/ {
                if (match($0, /taskId=[0-9]+/)) {
                    t = substr($0, RSTART + 7, RLENGTH - 7)
                }
            }
            END { if (t != "") print t }
        ')
        if is_uint "$tid"; then
            root "am task resize $tid $bl $bt $br $bb" >/dev/null 2>&1
            ok "Browser floating dibuka: $BROWSER_PKG ($blabel -> $bl,$bt,$br,$bb)"
            return 0
        fi
    fi
    ok "Browser dibuka ($mode_note): $BROWSER_PKG${BROWSER_URL:+ [$BROWSER_URL]}"
    return 0
}

# --- Main ---

if [ -z "$PKGS" ]; then
    detect_clones
fi

if [ -z "$PKGS" ]; then
    if [ "$OPEN_BROWSER" -eq 1 ]; then
        warn "tidak ada clone Roblox yang terdeteksi; lanjut buka browser floating saja"
        COUNT=0
    else
        die "tidak ada clone Roblox yang terdeteksi. Jalankan manual: arrange-window <package1> <package2> ..."
    fi
else
    COUNT=$(printf '%s\n' "$PKGS" | wc -l | tr -d ' ')
fi
GRID_COUNT=$COUNT
if [ "$SLOTS" -gt "$GRID_COUNT" ]; then
    GRID_COUNT=$SLOTS
fi
if [ "$GRID_COUNT" -lt 1 ]; then
    GRID_COUNT=1
fi
detect_screen

EFF_COLS=$COLS
if [ "$EFF_COLS" -lt 1 ]; then
    EFF_COLS=1
    while [ $((EFF_COLS * EFF_COLS)) -lt "$GRID_COUNT" ]; do
        EFF_COLS=$((EFF_COLS + 1))
    done
fi
ROWS=$(( (GRID_COUNT + EFF_COLS - 1) / EFF_COLS ))
CELL_W=$(( (SW - GAP * (EFF_COLS - 1)) / EFF_COLS ))
CELL_H=$(( (SH - OFFSET_TOP - GAP * (ROWS - 1)) / ROWS ))

if [ "$CELL_W" -lt 50 ] || [ "$CELL_H" -lt 50 ]; then
    die "ukuran grid terlalu kecil (${CELL_W}x${CELL_H}) untuk $GRID_COUNT slot di layar ${SW}x${SH}"
fi

EFF_OVERLAP=$OVERLAP
if [ "$ROWS" -lt 2 ]; then
    EFF_OVERLAP=0
elif [ "$EFF_OVERLAP" -gt $((CELL_H / 2)) ]; then
    EFF_OVERLAP=$((CELL_H / 2))
fi

if [ "$GRID_COUNT" -gt "$COUNT" ]; then
    printf '\n== Arrange Window (%d clone pada %d slot | layar %dx%d | grid %dx%d | gap %dpx | overlap %dpx)\n' \
        "$COUNT" "$GRID_COUNT" "$SW" "$SH" "$EFF_COLS" "$ROWS" "$GAP" "$EFF_OVERLAP"
else
    printf '\n== Arrange Window (%d clone | layar %dx%d | grid %dx%d | gap %dpx | overlap %dpx)\n' \
        "$COUNT" "$SW" "$SH" "$EFF_COLS" "$ROWS" "$GAP" "$EFF_OVERLAP"
fi

IDX=0
OK_COUNT=0
SKIP_COUNT=0
FAIL_COUNT=0

# Avoid subshell pipeline so counters persist in POSIX sh.
TMP_DIR="${TMPDIR:-${PREFIX:-/tmp}/tmp}"
mkdir -p "$TMP_DIR" 2>/dev/null || TMP_DIR="${HOME:-/tmp}"
TMP_LIST="$TMP_DIR/arrange_pkgs_$$.txt"
printf '%s\n' "$PKGS" > "$TMP_LIST"

while IFS= read -r pkg; do
    [ -z "$pkg" ] && continue
    IDX=$((IDX + 1))
    i=$((IDX - 1))
    col=$((i % EFF_COLS))
    row=$((i / EFF_COLS))
    if [ "$EFF_OVERLAP" -gt 0 ]; then
        row=$((ROWS - 1 - row))
    fi
    left=$((col * (CELL_W + GAP)))
    top=$((OFFSET_TOP + row * (CELL_H + GAP)))
    right=$((left + CELL_W))
    bottom=$((top + CELL_H))
    if [ "$row" -lt $((ROWS - 1)) ]; then
        bottom=$((bottom + EFF_OVERLAP))
    fi
    label=$(pos_label "$row" "$col" "$ROWS" "$EFF_COLS")

    if [ "$DRY_RUN" -eq 1 ]; then
        info "#$IDX $pkg ($label) -> left=$left top=$top right=$right bottom=$bottom"
        OK_COUNT=$((OK_COUNT + 1))
        continue
    fi

    if [ "$DO_VERIFY" -eq 1 ]; then
        cur=$(read_bounds "$pkg")
        if [ -z "$cur" ]; then
            warn "#$IDX $pkg ($label): belum ada data jendela (target: $left,$top,$right,$bottom)"
            FAIL_COUNT=$((FAIL_COUNT + 1))
        else
            # shellcheck disable=SC2086
            set -- $cur
            if same_bounds "$1" "$2" "$3" "$4" "$left" "$top" "$right" "$bottom"; then
                ok "#$IDX $pkg ($label): cocok ($1,$2,$3,$4)"
                OK_COUNT=$((OK_COUNT + 1))
            else
                warn "#$IDX $pkg ($label): beda! sekarang=$1,$2,$3,$4 target=$left,$top,$right,$bottom"
                FAIL_COUNT=$((FAIL_COUNT + 1))
            fi
        fi
        continue
    fi

    if is_running "$pkg"; then
        if [ "$DO_STOP" -eq 1 ]; then
            if ! stop_clone "$pkg"; then
                warn "#$IDX $pkg: gagal mematikan proses; dilewati agar tidak bentrok"
                FAIL_COUNT=$((FAIL_COUNT + 1))
                continue
            fi
        else
            warn "#$IDX $pkg ($label): masih jalan -> dilewati (tutup dulu atau pakai --stop)"
            SKIP_COUNT=$((SKIP_COUNT + 1))
            continue
        fi
    fi

    write_bounds "$pkg" "$left" "$top" "$right" "$bottom"
    wrc=$?
    if [ "$wrc" -ne 0 ]; then
        case "$wrc" in
            3) reason="folder data app tidak ditemukan (/data/data/$pkg)" ;;
            6) reason="gagal membuat file shared_prefs" ;;
            *) reason="gagal menulis XML (code $wrc)" ;;
        esac
        warn "#$IDX $pkg: $reason"
        FAIL_COUNT=$((FAIL_COUNT + 1))
        continue
    fi

    stored=$(read_bounds "$pkg")
    if [ -n "$stored" ]; then
        # shellcheck disable=SC2086
        set -- $stored
        if same_bounds "$1" "$2" "$3" "$4" "$left" "$top" "$right" "$bottom"; then
            extra=""
            case "$WRITE_OUT" in *CREATED*) extra=" [prefs baru dibuat]" ;; esac
            ok "#$IDX $pkg ($label) -> $left,$top,$right,$bottom$extra"
            OK_COUNT=$((OK_COUNT + 1))
        else
            warn "#$IDX $pkg: tulis $left,$top,$right,$bottom tapi terbaca $1,$2,$3,$4"
            FAIL_COUNT=$((FAIL_COUNT + 1))
        fi
    else
        warn "#$IDX $pkg: gagal verifikasi baca ulang"
        FAIL_COUNT=$((FAIL_COUNT + 1))
    fi
done < "$TMP_LIST"

rm -f "$TMP_LIST"

if [ "$OPEN_BROWSER" -eq 1 ] && [ "$DO_VERIFY" -eq 0 ]; then
    MAX_SLOTS=$((EFF_COLS * ROWS))
    # Put browser in the next free slot after clones; when fewer than 2 clones were
    # detected on a 3+ slot grid (e.g. --slots 4), place browser on the upper row
    # (last slot) so it never collides with Roblox clone #1/#2 on the bottom row.
    if [ "$COUNT" -lt 2 ] && [ "$MAX_SLOTS" -ge 3 ]; then
        bi=$((MAX_SLOTS - 1))
    else
        bi=$COUNT
        [ "$bi" -ge "$MAX_SLOTS" ] && bi=$((MAX_SLOTS - 1))
    fi
    bcol=$((bi % EFF_COLS))
    brow=$((bi / EFF_COLS))
    if [ "$EFF_OVERLAP" -gt 0 ]; then
        brow=$((ROWS - 1 - brow))
    fi
    bleft=$((bcol * (CELL_W + GAP)))
    btop=$((OFFSET_TOP + brow * (CELL_H + GAP)))
    bright=$((bleft + CELL_W))
    bbottom=$((btop + CELL_H))
    if [ "$brow" -lt $((ROWS - 1)) ]; then
        bbottom=$((bbottom + EFF_OVERLAP))
    fi
    blabel=$(pos_label "$brow" "$bcol" "$ROWS" "$EFF_COLS")
    if [ "$WATCH_ONLY" -eq 1 ]; then
        detect_browser
        if [ -n "$BROWSER_PKG" ] && ! is_running "$BROWSER_PKG"; then
            open_browser_floating "$bleft" "$btop" "$bright" "$bbottom" "$blabel"
        fi
    else
        open_browser_floating "$bleft" "$btop" "$bright" "$bbottom" "$blabel"
    fi

    if [ "$WATCH_BROWSER" -eq 1 ] && [ "$DRY_RUN" -eq 0 ] && [ -n "$BROWSER_PKG" ]; then
        WATCH_PID_FILE="${HOME:-/data/data/com.termux/files/home}/.arrange-window-watch.pid"
        if [ -f "$WATCH_PID_FILE" ]; then
            old_pid=$(cat "$WATCH_PID_FILE" 2>/dev/null)
            if is_uint "$old_pid" && [ "$old_pid" != "$$" ]; then
                kill "$old_pid" 2>/dev/null
            fi
        fi
        echo "$$" > "$WATCH_PID_FILE"
        trap 'rm -f "$WATCH_PID_FILE"; exit 0' INT TERM EXIT
        echo
        echo "Monitor browser floating aktif ($BROWSER_PKG, PID $$, cek tiap ${WATCH_INTERVAL} dtk). Tekan Ctrl+C untuk berhenti."
        no_win_streak=0
        while true; do
            stty isig 2>/dev/null
            sleep "$WATCH_INTERVAL"
            if ! is_running "$BROWSER_PKG"; then
                no_win_streak=0
                warn "Browser $BROWSER_PKG ketutup -> buka ulang floating..."
                open_browser_floating "$bleft" "$btop" "$bright" "$bbottom" "$blabel"
                continue
            fi
            has_window "$BROWSER_PKG"
            hw=$?
            if [ "$hw" -eq 0 ]; then
                no_win_streak=0
            elif [ "$hw" -eq 1 ]; then
                no_win_streak=$((no_win_streak + 1))
                if [ "$no_win_streak" -eq 2 ]; then
                    warn "Jendela $BROWSER_PKG hilang (proses masih hidup) -> coba tampilkan lagi..."
                    focus_browser "$BROWSER_PKG"
                elif [ "$no_win_streak" -ge 3 ]; then
                    no_win_streak=0
                    warn "Jendela $BROWSER_PKG tetap tidak muncul -> restart & buka ulang floating..."
                    open_browser_floating "$bleft" "$btop" "$bright" "$bbottom" "$blabel"
                fi
            fi
        done
    fi
fi

echo
if [ "$DRY_RUN" -eq 1 ]; then
    echo "Preview selesai ($OK_COUNT clone). Tidak ada file yang diubah."
elif [ "$DO_VERIFY" -eq 1 ]; then
    echo "Verifikasi selesai: $OK_COUNT cocok, $FAIL_COUNT belum cocok."
else
    echo "Selesai: $OK_COUNT diatur, $SKIP_COUNT dilewati, $FAIL_COUNT gagal."
    if [ "$SKIP_COUNT" -gt 0 ]; then
        echo "Tips: jalankan 'arrange-window --stop' untuk menutup clone yg aktif lalu atur otomatis."
    elif [ "$OK_COUNT" -gt 0 ]; then
        echo "Buka ulang clone dari rejoin lu, jendela otomatis terbuka sesuai grid."
    fi
fi

[ "$FAIL_COUNT" -eq 0 ]
