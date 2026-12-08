# Rejoin Engine

Clone yang belum login hanya menunggu `launchEmptyDelay` (default 5 detik), lalu
antrean lanjut meskipun jendela floating tidak terdeteksi. Tidak ada force-stop
untuk clone yang belum login.

Installer membuka Termux:Boot otomatis pada user/profile yang sama dengan Termux.
Reboot untuk auto-start baru dinyatakan siap setelah activity berhasil dibuka dan
status user tersebut `installed=true` serta `stopped=false`. Kalau belum siap,
pasang Termux:Boot dari sumber yang sama dengan Termux di profile itu, lalu ulang installer.

Trial logout PID: logout bot menghentikan hanya proses package target (termasuk
subproses), tanpa `am force-stop`, memverifikasi penghapusan cookie, lalu membuka
launcher biasa ke layar login tanpa link game. Logout gagal menahan target dari
rejoin, termasuk setelah restart engine; ulang logout untuk verifikasi/melepas hold.
Ini belum terbukti memperbaiki gangguan floating window pada device.

`/report` bot juga mengambil event proses Android terbaru untuk package clone
(`am_kill`, `am_proc_died`, `am_proc_start`, `am_anr`, `am_crash`), termasuk waktu
dan alasan yang tersedia. Tidak perlu export file manual dari cloud phone. Buffer
Android terbatas; report kosong bukan bukti clone tidak mati.

Diagnostik trial: `/clone test-close device:...` meminta konfirmasi lalu hanya
force-stop Clone4 (`com.apengjers.v6`), tanpa logout/hapus cookie/ubah service.
Target wajib unik, hidup, dan terverifikasi login; antrean loading/rejoin wajib
kosong. Monitor tetap boleh membuka target lagi. Bot hosting perlu branch ini
dan registrasi ulang slash command; lihat `setup.md`. Ini tes, bukan fix FC.

Branch `trial/no-login-autojoin` berbasis **4e289b4**, tanpa patch trial sesudahnya.
Login manual tidak memicu autojoin: home dibiarkan sampai proses ditutup manual atau
ada perintah rejoin. **Menu 5 Launch All tetap langsung membuka game** untuk akun
yang sudah login. Perlindungan home berlaku selama sesi engine, bukan lintas restart.

Rejoin menjalankan dan menjaga banyak clone Roblox (App Cloner + Delta) di cloud phone Android yang sudah di-root. Ditulis dalam **Lua** dan jalan di **Termux**. Clone dibuka satu per satu, dipantau terus, dan langsung di-rejoin kalau ke-kick, freeze, atau force close. Data utama disimpan di device; kontrol Discord opsional memakai bot terpisah (Render atau Railway).

> Panduan langkah demi langkah yang siap dibagikan: **[setup.md](setup.md)**

> Bot Discord sekarang tersedia di **[bot/](bot/README.md)**: slash command ephemeral,
> screenshot, preset, multi-clone, setting, Scripts dan Autoexecute. Deploy lewat
> **[render.yaml](render.yaml)** atau Railway ([panduan](bot/README.md#deploy-railway)); Node/npm hanya diperlukan di hosting bot, bukan di device.

---

## ⚡ Install (1 perintah)

**Yang perlu disiapkan dulu:**
- Root aktif (**Magisk** / **KernelSU**).
- **Termux** dan **Termux:Boot** dari sumber yang **sama** (dua-duanya F-Droid, atau dua-duanya GitHub).
- Di Termux, jalankan `termux-setup-storage` lalu pilih **Izinkan**.

**Install, atau update dari versi lama:**
```sh
curl -sL https://raw.githubusercontent.com/slophisticated/rejoin2/main/install.sh | sh
```

Tunggu sampai muncul **SELESAI**, lalu **reboot sekali**. Tiap langkah ditandai `[OK]` atau `[!!]`:

1. Paket Termux (`lua53 sqlite curl git`). Dilewati kalau semuanya sudah terpasang dan jalan, jadi install ulang cuma belasan detik. Paksa upgrade: `curl -sL .../install.sh | FULL_UPGRADE=1 sh`
2. Perintah `lua`
3. Cek root
4. Download Rejoin ke `~/rejoin`. Kalau folder lama sudah ada (termasuk hasil `git clone` dulu), config dan log tetap dipakai, jadi **tidak perlu `rm -rf`**.
5. Setting device: animasi mati, freeform / resizable / *force allow on external*, smallest width 600dp, izin Termux jalan di background, plus **semua suara mati** (volume 0, suara sentuh/getar), notif pop-up, auto-rotate, lokasi, sama scan Wi-Fi/Bluetooth di background dimatiin
6. Cek clone yang ada di config, menyalakan auto atur jendela, dan memasang script heartbeat ke Autoexecute Delta
7. Script boot (auto-update + auto-start)
8. Mengaktifkan Termux:Boot

**Yang otomatis di-allow:** dialog *"Let app always run in background?"*, aktivasi Termux:Boot, dan Developer options.
**Yang tetap perlu tap sekali:** izin root di Magisk (pilih *Grant*) dan izin storage (`termux-setup-storage`).

**Kalau muncul `[!!] Suara: volume alarm 0` tetapi nilainya tetap (misalnya 6):**
yang belum berhasil cuma pengaturan volume, bukan install Rejoin/Roblox. Installer
tetap lanjut. Buka **Setelan Android > Suara/Volume > Alarm** dan coba turunkan manual.
Android/ROM bisa membatasi volume atau tidak mendukung perintahnya. Output installer
sekarang menyertakan perintah cek dan coba ulang; lihat juga [panduan cek volume](setup.md#volume-gagal-diatur-saat-install).

Perintah yang sama aman dijalankan ulang kapan saja. Setelah install, **tidak perlu `git pull` lagi**: setiap boot, Rejoin update sendiri dari GitHub, lalu langsung jalan.

### 🪟 Install Arrange Window Saja (Tanpa Full Rejoin)

Kalau sudah pakai rejoin lain dan cuma mau ambil fitur **arrange window + device setup + auto-buka Via pas boot** (tanpa install Lua/Git/SQLite dan tanpa bentrok sama script boot rejoin lain):

**Rekomendasi pertama kali install (1 perintah, langsung lengkap):**
```sh
curl -sL https://raw.githubusercontent.com/slophisticated/rejoin2/main/install_window.sh | sh
```
*(Kalau clone Roblox sedang terbuka dan mau langsung ditutup & diatur saat itu juga, pakai `... | AUTO_STOP=1 sh`.)*

Perintah di atas otomatis mengerjakan 5 langkah:
1. Cek `curl` & root
2. Pasang perintah `arrange-window` ke `$PREFIX/bin/arrange-window`
3. Setting device lengkap (animasi mati, freeform/resizable, **smallest width 600dp**, izin background Termux, volume & mode sunyi) + atur grid `--slots 4` (2x2) + langsung buka browser **Via App Cloner (`mark.via.gq`)** di slot #3
4. Pasang script boot terpisah di `~/.termux/boot/start-arrange-window.sh` (log: `~/.arrange-window-boot.log`)
5. Aktivasi **Termux:Boot** — setelah selesai, **reboot sekali** supaya freeform/resizable aktif dan Via otomatis kebuka tiap boot

**Perintah lanjutan (opsional, bisa dipakai kapan saja di Termux):**
- `arrange-window --slots 4 --stop --open-browser` — tutup clone aktif (kill PID aman, bukan force-stop), atur grid 4 kotak (2x2), dan buka Via floating
- `arrange-window --slots 4 --watch-browser` — jaga browser floating tetap kebuka (auto buka ulang tiap 15 dtk kalau ketutup)
- `arrange-window --cols 4 --stop --open-browser` — ukuran grid 4 kolom sejajar (1x4) + buka browser floating
- `arrange-window --preview` — cek daftar clone & koordinat grid tanpa mengubah file apa pun
- `arrange-window --setup-device` — jalankan ulang setting device (600dp, animasi mati, mode sunyi)
- `arrange-window --uninstall` — hapus `arrange-window` beserta script boot-nya

---

## Fitur

### Antrean launch aman

Tiap clone ditunggu sampai masuk ke dalam game lewat heartbeat Delta (maksimal
`launchJoinTimeout`, default 60 detik). Jika heartbeat belum masuk setelah batas waktu
tersebut, engine otomatis melanjutkan antrean ke clone berikutnya tanpa menahan batch
selamanya. Jika clone mengalami Force Close (FC) atau proses mati saat loading, clone
tersebut otomatis diantrekan untuk recovery/buka ulang, dan antrean langsung berlanjut
ke clone berikutnya.

Clone yang belum login hanya menunggu jeda singkat `launchEmptyDelay` (default 5 detik),
lalu antrean lanjut tanpa force-stop. Tindakan manual (lewati satu / batalkan antrean)
tetap tersedia lewat Menu 14.
Referensi focus lama di dumpsys tidak dihitung sebagai jendela aktif.
Ikon floating yang terdeteksi tetap dibiarkan. Proses mati tidak dianggap sehat
dari heartbeat lama.
FC dengan akun masih login
dicoba ulang maksimal dua kali dengan jeda 10 detik, tetap di target yang sama.
Rejoin bot untuk target yang sedang ditunggu menggantikan percobaan lama memakai
link terbaru; target berikutnya yang sudah ada di batch tidak diantrekan dobel.
Timeout tetap tidak membuka clone berikutnya. Retry habis → gunakan Menu 14 atau
kirim rejoin baru; perintah bot tetap dilayani selama penantian.
Logout bot juga diantrekan: target lain menunggu slot loading selesai; logout target
aktif mengakhiri penantian join target itu secara terkendali. Balasan bot berarti
**diantrekan**, bukan sudah selesai; hasil eksekusi dicatat sebagai `[LOGOUT]` di log.
Autojoin setelah login tetap melalui jalur target yang sama dengan ganti preset.
Untuk pengecualian manual, buka **sesi Termux kedua → `lua main.lua` → Menu 14**:
lewati **satu** clone atau batalkan sisa antrean tanpa mematikan monitor. Skip manual
bisa menumpuk loading; engine tidak menjamin clone yang dilewati sudah siap.
Target yang dilewati/dibatalkan tidak langsung dipaksa recovery lagi; perlindungan
lepas saat heartbeat masuk atau kamu mengirim rejoin/Launch All baru.

Login manual dan inject bot hanya mengantrekan clone target; recovery tidak menyambar
clone yang sedang antre/loading. Inject Menu 7 dilakukan saat monitor berhenti lalu
pilih Menu 1 untuk autojoin target, bukan membuka halaman awal terlebih dahulu.
Kalau monitor masih jalan, gunakan inject bot atau hentikan monitor dulu.
Clone tanpa akun tetap tidak di-force-stop. Mode jeda/RSS lama hanya dipakai bila
heartbeat sengaja dimatikan. Selama antrean ditahan, bot dan satu pesan webhook tetap
dilayani; pemeriksaan recovery clone lain menunggu antrean selesai/dibatalkan.

- **Satu engine aja.** Buka Menu `1`/`5` pas engine boot masih jalan? Ditawarin stop engine itu terus lanjut di menu, biar ga ada 2 engine yang buka clone barengan.
- **Launch All berurutan.** Semua clone hidup di-stop duluan di awal batch (1 putaran, 1x tunggu RAM lega), baru clone dibuka satu per satu. Clone berikutnya baru dibuka setelah clone sebelumnya **benar-benar masuk game**: karakter sudah spawn dan aset selesai dimuat (lewat heartbeat Delta). Clone yang **sudah login dan terdeteksi username-nya dibuka duluan** (urut sesuai Menu 2), sedangkan clone yang belum login atau belum ada username dibuka **paling akhir** dengan jeda 5 detik tanpa menunggu heartbeat.
- **Auto rejoin.** Clone yang ke-kick, disconnect, freeze, atau force close dibuka ulang dan masuk ke game / private server lagi. Setelah launch/recovery, proses yang masih hidup tanpa heartbeat diberi waktu loading minimal 60 detik (atau `gracePeriod` kalau lebih besar), supaya penurunan RSS tidak memicu restart berulang. Kick, heartbeat yang berhenti, dan proses mati tetap ditangani.
- **Heartbeat Delta.** Script di Autoexecute Delta melaporkan status dari dalam game: in-game atau ke-kick, FPS, ping, dan memori. Kalau ke-kick, langsung rejoin tanpa menunggu.
- **Executor lain juga bisa.** Folder Autoexecute, Workspace, sama Scripts ngikutin executor yang dipake. Rejoin nyari sendiri semua folder autoexec executor di `/sdcard` (`Autoexecute`, `autoexec`, dll), masang script heartbeat ke semuanya, terus make executor yang heartbeat-nya paling baru. Dicek ulang tiap 5 menit, jadi ganti executor **ga perlu buka Termux**. Mau maksa pilih sendiri? Menu `10` → `10`. Script heartbeat cuma butuh `writefile`/`makefolder`, jadi jalan di executor apa aja yang punya fungsi itu. Status "minta key" cuma buat Delta.
- **Mode hemat.** Render 3D mati, FPS dibatasi, grafik paling rendah, suara mati. CPU dan RAM per clone turun banyak.
- **Auto atur jendela.** Jendela floating clone disusun jadi grid (4 clone → 2×2). Baris atas sedikit lebih tinggi supaya menu Roblox kelihatan sampai *More*. Posisi dicek terus.
- **Preset game + preset default.** Simpan link tiap game sebagai preset (mis. `A` = Steal an Egg, `B` = Fisch) dan pilih satu jadi **default**. Semua clone ikut default, kecuali yang dikasih preset khusus. **Ganti game semua clone = ganti default sekali** (Menu `11`). Rejoin-nya berurutan biar RAM ga numpuk. Link lama tiap clone otomatis dijadiin preset pas update.
- **Kontrol dari bot Discord.** Semua setting (preset, pindah game, clone, webhook, nama device, ganti device, jendela, mode hemat, jeda launch) bisa diatur dari slash command dengan balasan ephemeral. Device yang nanya ke bot (long poll di sela siklus monitor), jadi ga perlu IP publik dan command jalan ±1–2 detik setelah dikirim; snapshot lengkap tetap tiap ±30 detik. Bot-nya dibuat terpisah (spesifikasi: [docs/discord_bot_prd.md](docs/discord_bot_prd.md)), sambungin di Menu `9` → `10` cukup **daftarin HWID** sekali: `/hwid redeem hwid:<HWID>` di Discord (HWID ada di Menu `9` / akhir installer), ga ada yang perlu diisi di Termux. Secret lama masih bisa. Device lama yang udah diganti bisa dibuang dari daftar bot pakai `/device remove` (cuma device offline). Ada error? `/report` ngirim report lengkap device sebagai file, ga perlu buka Termux. Mau liat semua sekaligus? `/overview`: tiap device, clone-nya pake preset apa, daftar preset, sama Scripts/Autoexecute. URL bot diisi di `9`, atau taruh sekali di `remote_url.txt` di repo: device yang URL-nya kosong ngambil sendiri dari situ.
- **Laporan Discord webhook.** Satu pesan status di-update tiap 5 menit (RAM, CPU, suhu, uptime, dan memori per clone + screenshot). Kalau file license Delta hilang, muncul baris **🔑 Delta minta key** di pesan itu juga, ga ada pesan terpisah. Tiap pesan diberi nama device (diisi di Menu 9).
- **Cek login.** Akun diverifikasi ke Roblox. Clone yang belum login **tidak pernah di-force-stop**, tapi dibuka lagi kalau tertutup.
- **Restart tanpa sentuh tetangga.** Semua restart (autojoin, relaunch, recovery, inject, tulis jendela, buka layar login) cuma kill PID exact target dari `/proc/<pid>/cmdline`, tanpa `am force-stop`. Abis kill dikasih jeda 3 detik biar spike reda, baru nunggu RAM bebas minimal `launchMinFreeMb` (default 250 MB, tunggu maks `launchFreeWait` 45 dtk, bisa diubah dari bot `/config set`). Tiap stop dicatat dengan pid sebelum/sesudah + pid peer sebagai bukti.
- **Auto start + auto update saat boot** lewat Termux:Boot, tanpa jendela Termux. Config tidak tertimpa.
- **Setting device otomatis.** Animasi, freeform, smallest width, izin background, sama mode senyap (semua volume 0, suara sentuh/getar, notif pop-up, auto-rotate, lokasi, scan Wi-Fi/Bluetooth mati) diatur sekali dari installer. Device lama dapet mode senyap sekali lewat update. Mau balikin? `device_setup.sh --undo`.
- **Dashboard live** dengan username tiap clone, status berwarna, FPS/RAM dari heartbeat, dan progres launch.
- **Inject Cookie.** Masukkan token `.ROBLOSECURITY` ke clone. Token diverifikasi dulu sebelum ditulis. Kalau abis inject clone tetep logout, menu ngasih tau kemungkinan penyebabnya (proteksi lokasi Roblox / app ga baca cookie WebView) plus negara IP device. Ada juga **Logout akun** (Menu `7` → `4` atau bot `/clone logout`): revoke session Roblox dulu, cookie dihapus 1x kill (cek mati ulang sebelum tiap tulis DB, tanpa kill beruntun), dan clone ga di-rejoin lagi. Enak buat ngurangin beban pas RAM/CPU spike. Bisa dijadwalin dari bot (`/alarm set`, jam WIB, sekali atau tiap hari), dan cookie bisa di-inject dari Discord lewat popup privat (`/cookie inject`).
- **Script Manager.** Script disimpan di folder **Scripts** Delta (tambah / ganti / hapus, bisa dari 1 baris loadstring URL). **Autoexecute ngambil dari Scripts**: masukin = copy dari Scripts, keluarin = hapus copy-nya. Berlaku buat semua clone di device itu. Bisa dari Menu `6` atau bot Discord (`/script`, `/autoexec`).
- **Cek root di awal.** Kalau root belum diizinkan, `lua main.lua` langsung berhenti dengan petunjuk cara mengaktifkannya.
- **Prioritas rendah.** Clone di-`renice` / `ionice` supaya Termux dan sistem tetap responsif.

---

## Pemakaian

```sh
cd ~/rejoin && lua main.lua
```

| Menu | Isi |
|---|---|
| `1` Start Monitor | Pantau + sambungan bot, tanpa launch ulang clone yang lagi jalan |
| `2` Instances Manager | Package clone + link game / private server |
| `3` Settings | Pengaturan umum; `13` = jeda launch (`launchJoinTimeout`, `launchSettleDelay`, dst.) |
| `4` Logs & Report Error | `1` (default): **report error lengkap**. Info device + error/warning dari semua log (rejoin.log, boot.log + update, crash.log, launch.log) digabung, rahasia disensor (URL webhook, secret, HWID, cookie), disimpen ke `data/report.txt` + `/sdcard/Download/rejoin-report.txt`, terus **otomatis di-copy ke clipboard**. Tinggal paste. Lainnya: lihat rejoin.log / boot.log / crash.log. Menu ga bisa kebuka? `cd ~/rejoin && lua main.lua --report` |
| `5` Launch All + Monitor | Buka semua clone berurutan, lalu pantau |
| `6` Script Manager | Script di folder Scripts + masukin/keluarin dari Autoexecute (copy dari Scripts) |
| `7` Inject Cookie | Login clone pakai cookie, cek token, logout akun clone |
| `8` Dump Cookies (debug) | Cek baris cookie clone (value tidak ditampilkan) |
| `9` Discord (Webhook & Bot) | URL webhook, interval, screenshot, kirim tes, nama device, pakai pesan status lama, URL + secret bot, tes koneksi bot |
| `10` Jendela & Mode Hemat | Grid, heartbeat, mode hemat, batas FPS, tinggi tambahan baris atas |
| `11` Preset Game | Tambah/ubah/hapus preset, set preset default, toggle cari server sepi otomatis (pemain paling sedikit, tiap clone mencar ke server beda), atur clone (khusus / ikut default / link sendiri), semua clone ikut default (+ rejoin) |
| `12` Input Key Delta | Masukkan key Delta yang kamu dapat sendiri (ketikan disembunyikan, ga disimpan di config/log), juga bisa dari bot `/delta input-key`. Abis itu semua clone dibuka ulang satu per satu biar Delta baca key-nya |
| `13` Install APK dari GoFile | Tempel link GoFile yang kamu percaya, pilih APK (`1-3`, `1,3`, `all`), di-download ke `/sdcard/Download/Rejoin` terus dipasang pake root (`pm install`). Cuma gofile.io + https, file harus APK beneran |
| `14` Antrean Launch | Lihat status antrean, lewati satu clone, atau batalkan sisa antrean |
| `15` Auto-boot (Termux:Boot) | Pasang/lepas script auto-start boot dari menu, atau lihat 10 baris terakhir `boot.log`. Ga perlu jalanin `install.sh` lagi |
| `16` Uninstall | Hapus bersih total yang punya rejoin (script boot, script heartbeat di Autoexecute, dan folder repo `~/rejoin` beserta `config/` + `data/`). Daftarnya ditampilin dulu, wajib ketik `HAPUS`. Data clone & script lain di HP aman |
| `0` Exit | |

Baris paling atas menu menampilkan versi, apakah device di-install pakai cara instan, dan apakah auto-start boot aktif. Keluar dari monitor: **Ctrl+C**. Perubahan di menu 9 dan 10 langsung tersimpan.

Installer sekarang mendeteksi clone Roblox walau package-nya bukan `com.apengjers.*`.
Package config yang hilang dipasangkan ke clone terdeteksi yang belum dipakai;
package yang masih ada tidak diubah. Untuk menjalankan ulang deteksi:
`cd ~/rejoin && lua main.lua --fix-clones`. Cek hasil pasangan lewat Menu 2 sebelum
Launch All, terutama kalau tiap clone punya preset berbeda. Config sebelumnya
dibackup ke `data/config-before-clone-scan.lua` sebelum disimpan.

Menu `9` → `11` hanya mengecek autentikasi bot, tanpa mengambil atau menjalankan
antrean command. Tes ini membutuhkan bot terbaru (`POST /api/ping`); kalau bot lama
membalas 404, update deployment bot. Di Menu `2` → `3`, pilihan `d` (ikut default)
tetap tersimpan walaupun nama/package tidak diubah.

---

## Perintah berguna

| Perlu | Perintah |
|---|---|
| Update manual tanpa reboot | `sh ~/rejoin/update.sh` |
| Cek versi | `git -C ~/rejoin log --oneline -1` |
| Stop engine yang jalan dari boot | `kill $(cat ~/rejoin/data/monitor.pid)` |
| Matikan auto-update | `touch ~/rejoin/data/no-auto-update` |
| Matikan auto-start saat boot | `rm ~/.termux/boot/start-rejoin.sh` (install ulang untuk menyalakan lagi) |
| Setting device ulang / kembalikan ke bawaan | `sh ~/rejoin/device_setup.sh` / `sh ~/rejoin/device_setup.sh --undo` |
| Ganti smallest width (angka diingat) | `SMALLEST_WIDTH=700 sh ~/rejoin/device_setup.sh` |
| Update log ke Discord (template: `tools/update_log_template.lua`) | Otomatis: taruh file di `tools/update_logs/` lalu push ke `main` (butuh secret repo `UPDATE_LOG_WEBHOOK`). Manual: `lua tools/update_log.lua <file> --send <webhook_url>` |
| Jalan tanpa menu (seperti boot) | `cd ~/rejoin && lua main.lua --headless --start-monitor --auto-launch` |

Hanya satu engine yang boleh jalan. Kalau engine dari boot masih aktif dan kamu buka menu `1` / `5`, muncul pesan `engine lain masih jalan`. Stop dulu engine boot-nya dengan perintah di atas.

---

## Konfigurasi

Semua bisa diatur dari menu. Isinya tersimpan di `config/config.lua` dan tetap aman saat update atau install ulang.

Link game per clone (`privateServer`) menerima:

| Jenis | Contoh |
|---|---|
| Game publik | `https://www.roblox.com/games/107778070777162/Steal-An-Egg` |
| Private server | `https://www.roblox.com/share?code=62e6ddb1dc13094d872ea3f91ec427c8&type=Server` |
| Deep link | `roblox://experiences/107778070777162` |

Link game publik otomatis diubah ke deep link supaya langsung join. Link private server dibuka apa adanya.

---

## Troubleshooting

Tabel lengkap ada di **[setup.md](setup.md)** (bagian Troubleshooting). Log yang paling sering dipakai:

```sh
cat ~/rejoin/data/boot.log                                               # boot / auto-update
grep -E "\[LOGIN\]|\[STATUS\]" ~/rejoin/data/rejoin.log | tail -40       # status & login
grep -E "launching|in game|heartbeat" ~/rejoin/data/rejoin.log | tail -20 # urutan Launch All
```

Riwayat perubahan: **[docs/changelog.md](docs/changelog.md)**.

Ngembangin pake AI agent (opencode, dll)? Konteks project, aturan teknis, dan alur kerja ada di **[AGENTS.md](AGENTS.md)**.

---

## Struktur project

```
rejoin/
├── main.lua            # entry point + main menu
├── install.sh          # installer 1 perintah
├── update.sh           # auto-update (dipanggil saat boot)
├── termux-boot.sh      # engine saat boot (restart otomatis)
├── device_setup.sh     # setting device (root)
├── run.sh              # pengawas terminal (Ctrl+C)
├── config/             # config.lua (punyamu) + template.lua
├── core/               # menu & config
├── managers/           # monitor, recovery, heartbeat, webhook, window_layout, auth, ...
├── scripts/            # rejoin_heartbeat.lua (dipasang ke Autoexecute Delta)
├── utils/              # shell, file, timer, ...
└── data/               # log & status runtime (rejoin.log, boot.log, monitor.pid)
```

Semua state (`config/`, `data/`) selalu dialamatkan **absolut** ke folder repo, jadi
engine aman dijalankan dari folder mana pun (`lua ~/rejoin/main.lua`). Mau pindah root
(misal ke SD card)? Set `REJOIN_HOME=/sdcard/rejoin`. Jangan pindahin `data/` pas
engine masih jalan.

---

## Lisensi / Kontribusi

Rejoin dirilis dengan lisensi **GNU GPL v3.0 atau lebih baru** ([LICENSE](LICENSE)). Bebas dipakai, dipelajari, diubah, dan dibagikan; versi modifikasi yang dibagikan atau dijual **wajib** tetap open source dengan lisensi yang sama dan mencantumkan sumber aslinya.

Mau kontribusi? Baca **[CONTRIBUTING.md](CONTRIBUTING.md)** (cara tes, gaya kode, aturan penting) lalu kirim pull request.

Gunakan dengan bijak sesuai ketentuan platform Roblox dan kebijakan masing-masing perangkat.
