#!/data/data/com.termux/files/usr/bin/sh
# Standalone installer for arrange-window (floating window grid only, without full rejoin).
#
#   curl -sL https://raw.githubusercontent.com/slophisticated/rejoin2/main/install_window.sh | sh
#
# Optional env vars:
#   SETUP_DEVICE=0   skip freeform / resizable / smallest width 600dp setup (default: 1 = on)
#   AUTO_STOP=1      stop running clones immediately during install to apply layout right away
#   REJOIN_BRANCH=.. branch to download from (default: main)

BRANCH=${REJOIN_BRANCH:-main}
RAW_URL=${RAW_URL:-"https://raw.githubusercontent.com/slophisticated/rejoin2/$BRANCH/arrange_window.sh"}
BIN_DIR="${PREFIX:-/data/data/com.termux/files/usr}/bin"
TARGET="$BIN_DIR/arrange-window"
PROBLEMS=0

ok()   { printf '  [OK] %s\n' "$*"; }
warn() { printf '  [!!] %s\n' "$*"; PROBLEMS=$((PROBLEMS + 1)); }
die()  { printf '  [XX] %s\n' "$*"; printf '\nInstall berhenti.\n'; exit 1; }
step() { printf '\n== %s\n' "$*"; }

if [ -z "$PREFIX" ] || [ ! -d "$PREFIX" ]; then
    echo "Jalankan installer ini di dalam Termux."
    exit 1
fi

step "1/3 Cek curl & root"
if command -v curl >/dev/null 2>&1; then
    ok "curl tersedia"
else
    die "curl tidak ditemukan. Jalankan: pkg install curl"
fi

ROOT_OK=0
if su -c id </dev/null 2>/dev/null | grep -q 'uid=0'; then
    ROOT_OK=1
    ok "root aktif"
else
    warn "root belum aktif. Buka Magisk/KernelSU -> Superuser -> izinkan Termux, lalu jalankan: arrange-window"
fi

step "2/3 Download arrange-window"
mkdir -p "$BIN_DIR" || die "tidak bisa membuat folder $BIN_DIR"
TMP_FILE="$TARGET.tmp.$$"
if curl -fsSL "$RAW_URL" -o "$TMP_FILE" </dev/null 2>/dev/null; then
    # Verify we got the shell script and not an HTML error page.
    if head -n 1 "$TMP_FILE" | grep -q '^#!'; then
        mv -f "$TMP_FILE" "$TARGET" || die "gagal menyimpan ke $TARGET"
        chmod +x "$TARGET"
        ok "terpasang di $TARGET"
    else
        rm -f "$TMP_FILE"
        die "file yang terunduh bukan script valid ($RAW_URL)"
    fi
else
    rm -f "$TMP_FILE"
    die "gagal mengunduh $RAW_URL (cek koneksi internet / GitHub)"
fi

step "3/3 Setting device (600dp), arrange-window & buka browser floating"
if [ "$ROOT_OK" -eq 1 ]; then
    if [ "${SETUP_DEVICE:-1}" = 1 ]; then
        "$TARGET" --setup-device </dev/null
    fi
    set -- --slots "${SLOTS:-4}" --open-browser
    [ "${AUTO_STOP:-0}" = 1 ] && set -- "$@" --stop
    [ -n "${BROWSER:-}" ] && set -- "$@" --browser "$BROWSER"
    [ -n "${BROWSER_URL:-}" ] && set -- "$@" --browser-url "$BROWSER_URL"
    "$TARGET" "$@" </dev/null
else
    warn "dilewati karena root belum aktif"
fi

echo
echo "SELESAI! Perintah 'arrange-window' sudah bisa dipakai kapan saja dari Termux:"
echo "  arrange-window --slots 4 --stop --open-browser -> ukuran 4 kotak (2x2) + buka browser floating"
echo "  arrange-window --slots 4 --watch-browser       -> jaga browser floating tetap kebuka (auto buka ulang)"
echo "  arrange-window --cols 4 --stop --open-browser  -> ukuran 4 kolom (1x4) + buka browser floating"
echo "  arrange-window --preview                       -> lihat grid tanpa ubah apa-apa"
echo "  arrange-window --setup-device                  -> aktifkan freeform, resizable & 600dp"
echo "  arrange-window --help                          -> lihat semua opsi"
echo "  arrange-window --uninstall                     -> hapus arrange-window"
