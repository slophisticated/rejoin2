## 📝 Rejoin Installation Guide

## Arrange Window saja (tanpa full Rejoin)

Kalau sudah pakai rejoin lain dan cuma mau ambil fitur atur grid jendela floating App Cloner:
```sh
curl -sL https://raw.githubusercontent.com/slophisticated/rejoin2/main/install_window.sh | sh
```
Script `arrange-window` terpasang di `$PREFIX/bin/arrange-window` (tidak butuh Lua/Git/SQLite dan tidak menyentuh Termux:Boot).
- Jalankan `arrange-window --stop` untuk menutup clone yang sedang aktif (via kill PID aman, bukan `am force-stop`) lalu langsung menata grid.
- Jika hanya pasang 2 clone tapi mau ukuran grid 4 kotak (2x2) + sekalian buka browser floating: `arrange-window --slots 4 --stop --open-browser` (atau `--cols 4` untuk 4 kolom sejajar).
- Jalankan `arrange-window --setup-device` jika freeform / resizable / smallest width 600dp belum aktif.
- Jalankan `arrange-window --uninstall` untuk menghapus.

## Volume gagal diatur saat install

Kalau langkah **5/8 Setting device** menampilkan `[!!] Suara: volume alarm 0`
tetapi nilainya tetap (contoh: 6), itu peringatan pengaturan volume saja.
Instalasi tetap lanjut; tidak perlu install ulang Rejoin.

1. Buka **Setelan Android > Suara/Volume > Alarm**, lalu coba turunkan manual.
2. Cek dari Termux (izinkan root jika diminta):
   ```sh
   su -c "media volume --stream 4 --get" </dev/null
   su -c "media volume --stream 4 --set 0" </dev/null
   su -c "media volume --stream 4 --get" </dev/null
   ```
3. Kalau `media` tidak tersedia, ganti `media` dengan `cmd media_session` pada
   ketiga perintah di atas. Installer terbaru menampilkan perintah sesuai device.
4. Kalau nilainya tetap atau muncul error, kirim output perintahnya. Bisa karena
   batasan Android/ROM atau perintah volume tidak didukung; penyebab pastinya perlu
   dilihat dari hasil cek, bukan dari angka volume saja. Volume alarm yang belum
   berhasil dimatikan tidak berarti volume media/game juga gagal.

## Antrean launch / Delta minta key

### Trial logout proses target

Update device ke branch `trial/no-login-autojoin`, lalu gunakan `/clone logout`
seperti biasa; tidak perlu deploy bot lagi. Target yang berisi cookie dihentikan
melalui PID exact package/subproses, bukan `am force-stop`. Proses harus terbukti
mati sebelum DB ditulis; jika Android terus menghidupkannya, logout ditolak tanpa
fallback force-stop. Cookie dihapus dan dicek ulang; login harus terverifikasi false
sebelum launcher dibuka tanpa deep link game. Clone kosong tidak dihentikan.

Saat gagal, `data/logout_hold_<package>.txt` menahan auto-rejoin/Launch All target
bahkan setelah restart engine. Periksa error `[LOGOUT]` lewat `/report`, lalu ulang
logout target yang sama; jangan hapus hold untuk memaksa membuka akun buyer.
Hold hanya berlaku untuk engine versi trial ini, bukan versi lama saat rollback.
Pantau apakah target kembali ke layar login dan jendela clone lain tetap ada.
Kirim `/report` segera sesudah tes. Tidak ada perubahan service atau recovery biasa;
kill PID tetap eksperimental dan berisiko mengganggu App Cloner. Uji saat akun aman.

Untuk investigasi jendela hilang/FC, jalankan `/report` lewat bot sesegera mungkin
setelah kejadian. Report otomatis membaca maksimal 2000 event Android terbaru dan
menyertakan 80 event proses terakhir yang cocok dengan package clone terdaftar.
Tidak ada force-stop, penghapusan log, atau perubahan service saat mengambilnya.
Jika izin root/logcat gagal, bagian report menyatakan gagal; jika tidak ada event
cocok, report menyatakan kosong. Ring buffer bisa tergeser, jadi kosong tidak
membuktikan proses tetap hidup. Update kode device cukup; bot tidak perlu redeploy
untuk tambahan isi report ini. Kirim attachment `/report` seperti biasa.

### Tes penutupan Clone4 dari Discord

Deploy/restart bot dari branch `trial/no-login-autojoin` (bukan `main`); startup
bot otomatis mendaftarkan slash command. Untuk registrasi manual gunakan
`npm run register` dari folder `bot` dengan env hosting yang sama. Update kode
device ke branch ini juga; update Lua saja tidak menambahkan command Discord.

Biarkan monitor aktif, tunggu antrean launch/rejoin selesai dan Clone4 masih login.
Dari Discord **di device lain**, jalankan `/clone test-close device:<device tes>`
dan tekan **Tutup Clone4**. Target tetap `com.apengjers.v6`; tidak ada opsi all atau
clone lain. Command hanya force-stop, tanpa mencabut sesi, mengubah cookie, atau
mengubah service Android. Clone kosong/tidak terverifikasi login tidak ditutup.
Monitor boleh membuka Clone4 lagi. Amati apakah jendela clone lain hilang tepat
saat Clone4 menutup, bukan saat pindah aplikasi. Tes saat akun buyer aman karena
clone lain masih berisiko terganggu. Ini diagnostik, bukan perbaikan penyebab FC.

Branch `trial/no-login-autojoin` memakai baseline 4e289b4 dengan autojoin setelah
login manual dimatikan. Menu 5 Launch All, rejoin preset/bot dan recovery tetap ada.
Setelah login manual di monitor, tutup proses target untuk mengantrekan join; tombol
X yang hanya menyembunyikan jendela belum tentu cukup. Home terlindung dari recovery
heartbeat/RSS selama sesi engine itu. Branch ini tidak mengubah service Android.

Logout bot pada branch percobaan memakai slot yang sama: logout target lain ditunda
sampai target loading selesai; logout target aktif diproses oleh pemilik slot dan
mengakhiri penantian join lama. Bot membalas "logout diantrekan"; cek `[LOGOUT]` di
`data/rejoin.log` untuk hasil akhir. Setelah login ulang, hanya target itu diantrekan
untuk autojoin. Logout tetap menutup target yang masih login untuk menghapus cookie
dengan aman; clone tanpa akun tidak di-force-stop. Tidak menjamin Android/App Cloner
tidak menutup proses lain; perlu tes device. Logout dari menu proses terpisah belum
ikut antrean bot ini.

Percobaan terbaru: layar login juga menahan slot sampai jendela/overlay App Cloner
terdeteksi dan jeda `launchEmptyDelay` selesai. Proses hidup tanpa jendela tidak lagi
dilewati: setelah dua pemeriksaan, buka ulang diantrekan tanpa force-stop. Jika gagal
muncul, gunakan Menu 14; engine tidak menembakkan launch berulang otomatis.

Heartbeat aktif: clone yang masih login menunggu heartbeat sesi baru sebelum clone berikutnya dibuka.
RSS tinggi bukan bukti siap, dan timeout tidak lagi memindahkan antrean ke jeda tetap.
Setelah `launchJoinTimeout` (0 berarti default 240 detik), dashboard menampilkan
alasan antrean ditahan. Urus key/executor sendiri; heartbeat masuk → lanjut otomatis.
Key di disk hanya petunjuk, bukan jaminan key valid. Username bentrok perlu diperbaiki.
Login dicek ulang tiap 30 detik saat menunggu heartbeat, atau lebih cepat setelah
proses mati terdeteksi dua kali berturut-turut. Terkonfirmasi belum login → jeda
`launchEmptyDelay` (default 5 detik), lanjut clone berikutnya tanpa force-stop.
FC saja atau hasil cek gagal/tidak pasti tidak melepas antrean.
Di branch percobaan `trial/single-loading-slot`, FC dengan login valid mendapat
maksimal dua retry. Buka ulang layar login juga lewat antrean, bukan launch langsung
dari loop monitor. Ikon floating/proses hidup tanpa jendela tidak dibuka ulang otomatis;
proses mati mengalahkan heartbeat lama pada pemeriksaan kesehatan. Tiap retry
menunggu 10 detik. Slot loading tetap milik
target itu: timeout/retry habis tidak membuka target lain. Rejoin bot untuk target
aktif menggantikan percobaan lama dengan link terbaru tanpa menambah slot loading.
Untuk mencoba branch ini pada instalasi dev, hentikan engine dulu lalu jalankan:
```sh
cd ~/rejoin
git fetch origin trial/single-loading-slot
git switch -c trial/single-loading-slot --track origin/trial/single-loading-slot
sh run.sh
```
Jangan reboot selama percobaan: auto-update boot tetap mengikuti kebijakan installer
yang ada. Kembali ke versi normal setelah engine dihentikan: `git switch main`.

Untuk lewati **satu** clone atau batalkan sisa antrean: buka sesi Termux kedua,
jalankan `cd ~/rejoin && lua main.lua`, pilih **Menu 14**. Monitor tetap jalan setelah
cancel; skip berarti kamu menerima risiko loading clone sebelumnya belum selesai.
Selama menunggu, bot/webhook tetap aktif, recovery clone lain menunggu.
Cookie inject Menu 7: stop monitor dulu, inject target, lalu Menu 1 untuk autojoin
target melalui antrean yang sama. Jika monitor aktif gunakan `/cookie inject` di bot
setelah antrean sebelumnya selesai. Jangan pilih Launch All jika hanya ingin target.

## 🤖 Bot Discord (opsional)

Kode bot ada di **[bot/](bot/README.md)** dan blueprint Render ada di
**[render.yaml](render.yaml)**. Kalau Render minta kartu, pakai Railway (bagian *Deploy Railway* di panduan bot). Ikuti panduan bot untuk membuat aplikasi Discord,
invite, mengisi env dan deploy. Setelah URL hosting tersedia, isi `remote_url.txt`
lalu push ke `main`; tiap device cukup memakai secret yang sama (menu `9` → `10`).
Cara paling gampang: **daftar HWID**. HWID device muncul di akhir installer / Menu `9`;
ketik `/hwid redeem hwid:<HWID>` di Discord, selesai — ga ada yang perlu diisi di Termux.
(Owner bot sekali isi env `HWID_USERS` + volume `DATA_DIR` di Railway.)
Mau berbagi bot sama temen tapi device-nya terpisah? Tambah env `OWNERS`
(`idDiscord:secret`, satu secret per owner) — tiap orang cuma lihat device miliknya.
Jalankan monitor supaya command diproses. Node/npm hanya dipasang di hosting bot;
installer, boot, dan auto-update device tetap dipakai seperti biasa.

Balasan bot seluruhnya ephemeral dan hanya untuk owner yang didaftarkan. Mulai
dengan `/devices`, `/status`, lalu `/screenshot`. Banyak device Redfinger boleh
berbagi IP: pembatas 60 request/menit per IP hanya berlaku untuk auth gagal.
Command yang timeout tetap antre dan dijalankan ketika device online lagi.
Selama monitor jalan, command dari bot dikerjain ±1–2 detik setelah dikirim (device
long poll ke `/api/poll` di sela siklus monitor). Butuh bot versi terbaru: deploy ulang
bot di Railway; bot lama tetap jalan, cuma balik ke jeda `remote.interval`.

Menu `9` → `11` (Tes koneksi bot) hanya memeriksa autentikasi, jadi command yang
antre tetap menunggu monitor. Update deployment bot bersama engine agar endpoint
`/api/ping` tersedia; bot lama akan menampilkan pesan perlu update (HTTP 404).
Kalau memakai volume dan channel HWID bersamaan, `/hwid remove` menghapus kedua
salinannya; kegagalan menghapus pesan channel ditampilkan supaya bisa dicoba ulang.

Setelah launch/recovery, clone yang masih hidup tanpa heartbeat diberi waktu loading
minimal 60 detik (`gracePeriod` lebih besar juga dipakai). Kick/proses mati tetap
ditangani. Restart cuma kill PID exact target dari `/proc/<pid>/cmdline` tanpa
`am force-stop`; link game nunggu RAM bebas `launchMinFreeMb` (default 250 MB,
maks `launchFreeWait` 45 dtk). Mengubah preset clone ke `d` (ikut default) di Menu
`2` → `3` langsung tersimpan tanpa perlu mengubah nama atau package.

## ⚡ Step 1: Root, Termux & Termux:Boot
1. **Root** harus aktif (**Magisk** / **KernelSU**). Buka **Superuser** → pastikan **Termux** diizinkan.
2. Install **[Termux](https://f-droid.org/packages/com.termux/)** dan **[Termux:Boot](https://f-droid.org/packages/com.termux.boot/)** dari **sumber yang sama** (dua-duanya F-Droid, atau dua-duanya GitHub).
   *Termux:Boot itu aplikasi (APK), bukan paket — `pkg install termux-boot` memang selalu gagal.*
3. Buka **Termux**, lalu izinkan akses storage (dibutuhkan untuk folder Delta):
💻 Desktop Copy:
```bash
termux-setup-storage
```
📱 Mobile Copy:
`termux-setup-storage`
*Pilih **Izinkan** saat diminta.*

## 📦 Step 2: Install (1 perintah)
💻 Desktop Copy:
```bash
curl -sL https://raw.githubusercontent.com/slophisticated/rejoin2/main/install.sh | sh
```
📱 Mobile Copy:
`curl -sL https://raw.githubusercontent.com/slophisticated/rejoin2/main/install.sh | sh`

Tunggu sampai muncul **SELESAI**. Installer mengerjakan 8 langkah dan menandai tiap langkah `[OK]` / `[!!]`:
1. Paket Termux (`lua53 sqlite curl git`) — dilewati kalau sudah lengkap, jadi install ulang cepat
2. Perintah `lua`
3. Cek root
4. Download Rejoin ke `~/rejoin` (config lama tetap dipakai kalau install ulang)
5. **Setting device otomatis** + auto atur jendela floating (grid) dinyalakan: animasi mati, Developer options (*Force allow apps on external*, *Force activities to be resizable*, *Enable freeform windows*, *Enable non-resizable in multi-window*), Smallest width 600dp, izin Termux jalan di background (dialog *"always run in background"* tidak muncul lagi), mode senyap (semua volume 0, suara sentuh/getar/kunci layar/charging mati, notif pop-up mati biar ga nutupin clone, auto-rotate, lokasi, scan Wi-Fi/Bluetooth di background mati) — plus script heartbeat ke folder Autoexecute Delta
6. Cek clone di config terpasang di device
7. Script auto-start + auto-update saat boot
8. Aktifkan Termux:Boot (layar Termux:Boot bisa terbuka sendiri — kembali saja ke Termux)

*Ada `[!!]`? Ikuti petunjuk di baris itu, lalu jalankan perintah install lagi (aman diulang). Kalau `[!!]` di langkah 8: tap ikon Termux:Boot sekali, lalu install lagi.*
*Setelah selesai, **reboot sekali** supaya freeform/resizable aktif.*

## 🚀 Step 3: Run & Setup
💻 Desktop Copy:
```bash
cd ~/rejoin && lua main.lua
```
📱 Mobile Copy:
`cd ~/rejoin && lua main.lua`

1. **Instances** — menu `2`: sesuaikan package clone (mis. `com.apengjers.v3`) + link game / Private Server tiap clone.
2. **Jeda launch** — menu `3` → `13`: `launchJoinTimeout` (default 60 dtk: maks tunggu clone **masuk game** lewat heartbeat Delta sebelum clone berikutnya) dan `launchSettleDelay` (20 dtk, dipakai kalau heartbeat tidak ada), lalu `15) Save and Exit`.
3. **Jendela & Mode Hemat** — menu `10` (pilih nomor, langsung tersimpan):
   - Auto atur jendela floating (grid) — sudah **nyala** dari installer. Baris atas numpuk 80 px ke baris bawah biar menu Roblox sampai *More* kelihatan (pilihan `9`, 0 = grid biasa)
   - Heartbeat Delta (status dari dalam game, langsung rejoin kalau ke-kick)
   - **Executor** (pilihan `10`): biasanya ga perlu disentuh. Rejoin masang script heartbeat ke semua executor yang ada di `/sdcard` dan otomatis make executor yang lagi jalan (heartbeat paling baru, dicek tiap 5 menit). Pilihan ini cuma buat maksa pilih sendiri / ketik path.
   - Mode hemat (render 3D mati, FPS dibatasi, grafik rendah) + batas FPS
4. **Preset Game** — menu `11`: `1)` tambah preset (kode `A`, nama game, link, opsi server sepi). Mode **Server Sepi** (pilihan `6` atau pas buat preset) otomatis mengambil server publik dengan pemain paling sedikit via API Roblox, dan membagi clone ke server yang berbeda-beda (mencar). Preset pertama otomatis jadi **default** dan semua clone ikut. Joki game lain? Tambah preset `B`, terus `4)` kasih ke clone tertentu (khusus), atau `3)` jadiin `B` default buat mindahin semua clone yang ikut default. Kalau engine lagi jalan, clone yang diubah langsung di-rejoin satu per satu. Link lama tiap clone otomatis dijadiin preset pas update. Clone baru di menu `2` otomatis ikut default.
5. **Discord Webhook** (opsional) — menu `9`: `1)` paste URL webhook channel (Discord → Edit Channel → Integrations → Webhooks → New Webhook → Copy Webhook URL), isi `7) Nama device` (mis. nama di Redfinger, biar tiap device kebedain), lalu `6) Kirim tes sekarang`. Status di-update tiap 5 menit + screenshot, cuma satu pesan. Kalau **Delta minta key** (file license hilang), muncul baris 🔑 di pesan status itu.
   *Ganti / replace device?* Pakai URL webhook yang sama, lalu `8) Pakai pesan status lama` → paste link pesan status device lama (Discord: klik kanan pesan → Copy Message Link). Device baru meneruskan pesan itu, jadi tidak ada pesan yang nyangkut.
6. **Script** (opsional) — menu `6`: `1)` tambah script ke folder Scripts (atau `2)` dari loadstring URL), lalu `4)` masukkan ke Autoexecute biar jalan otomatis di semua clone. `5)` keluarin dari Autoexecute (script di Scripts tetap ada).
7. **Bot Discord** (opsional, kalau udah punya bot sesuai `docs/discord_bot_prd.md`) — menu `9` → `10)` secret (sama dengan `DEVICE_SECRET` di bot), lalu `11)` tes koneksi. URL bot bisa diisi manual di `9)`, atau taruh sekali di `remote_url.txt` di repo (push ke `main`): device yang URL-nya kosong otomatis ngambil dari situ, jadi tiap device cukup diisi secret. Perintah dari bot dijalankan selama monitor jalan.
8. **Start** — menu `5` (Launch All + Monitor) buat buka semua clone, atau menu `1` (Start Monitor) kalau clone udah jalan dan cuma mau nyalain monitor + bot lagi. Keluar: **Ctrl+C**.
*Clone yang sudah login dibuka duluan, satu per satu: tiap clone ditunggu sampai heartbeat-nya bilang masuk game, baru clone berikutnya. Clone yang belum login atau belum ada username dibuka paling akhir dan tidak ditunggu heartbeat-nya.*

## 🔁 Auto Start & Update

Launch All tidak menunggu jendela/heartbeat clone yang belum login atau belum ada username: cukup jeda
`launchEmptyDelay` (default 5 detik), lalu lanjut clone berikutnya tanpa force-stop.

Di langkah 8/8, installer membuka Termux:Boot otomatis pada user/profile Termux.
Kalau muncul **“Auto-start siap; boleh reboot”**, lu bisa langsung reboot.
Status harus `installed=true` dan `stopped=false` pada user yang sama; error membuka
activity sekarang ditampilkan. Kalau muncul **“Auto-start BELUM siap”**, pasang
Termux:Boot dari sumber yang sama dengan Termux di profile itu, lalu ulang installer.

**Clone dari pembuat lain:** installer mencoba mendeteksi dari package dan activity
Roblox, bukan wajib bernama `com.apengjers.*`. Config dengan package yang hilang
otomatis dipasangkan ke clone yang terdeteksi dan belum digunakan. Bisa diulang:
`cd ~/rejoin && lua main.lua --fix-clones`. Cek pasangan di Menu 2 sebelum Launch All;
scan tidak bisa menebak akun/preset mana yang seharusnya cocok. Backup config lama:
`data/config-before-clone-scan.lua`. Kalau tidak ditemukan, config tidak dipaksa berubah.

Cukup **reboot** cloud phone: Rejoin otomatis **update dari GitHub** lalu jalan sendiri (±10 detik setelah boot, tanpa jendela Termux). Config kamu tidak tertimpa.

| Perlu | Perintah |
|---|---|
| Update manual tanpa reboot | `sh ~/rejoin/update.sh` |
| Stop engine yang jalan dari boot | `kill $(cat ~/rejoin/data/monitor.pid)` |
| Pindah folder data (mis. ke SD card) | `export REJOIN_HOME=/sdcard/rejoin` sebelum start |
| Matikan auto-update | `touch ~/rejoin/data/no-auto-update` |
| Pasang / lepas auto-boot tanpa installer | menu `15` (Auto-boot), atau `cat ~/.termux/boot/start-rejoin.sh` buat cek isinya |
| Uninstall bersih | menu `16` (Uninstall) — hapus script boot, script heartbeat, dan folder repo `~/rejoin` (termasuk `config/` + `data/`). Lewat terminal: `rm -rf ~/.termux/boot/start-rejoin.sh ~/rejoin` |
| Setting device ulang / kembalikan | `sh ~/rejoin/device_setup.sh` / `sh ~/rejoin/device_setup.sh --undo` (volume balik ke setengah, setting senyap balik ke bawaan Android) |
| Tampilan kekecilan / kegedean (default 600, angka tersimpan) | `SMALLEST_WIDTH=800 sh ~/rejoin/device_setup.sh` lalu buka ulang clone |
| Install ulang (config tetap) | perintah di Step 2 |

*Mau pakai menu manual saat engine boot sedang jalan? Stop engine boot dulu (perintah di atas), kalau tidak muncul pesan `engine lain masih jalan`.*

## 🛠️ Troubleshooting
| Masalah | Solusi |
|---|---|
| `CANNOT LINK EXECUTABLE ... libcurl` | `apt update && apt full-upgrade -y`, lalu ulangi install |
| `[XX] Root belum aktif` saat buka rejoin | Magisk/KernelSU → Superuser → izinkan Termux (Grant). Cek `su -c id` harus muncul `uid=0`, lalu `lua main.lua` lagi |
| `dpkg was interrupted` / installer gagal di langkah 1 | `dpkg --configure -a && apt --fix-broken install -y`, lalu ulangi install (installer terbaru membereskannya sendiri) |
| Device lama (abis replace) nyangkut di `/devices` | `/device remove device:<nama lama>` → konfirmasi. Cuma bisa buat device offline. Pakai HWID? Hapus juga `/hwid remove hwid:<HWID lama>` |
| Delta minta key | Ambil key sendiri dari Delta, terus masukin di menu `12` atau bot `/delta input-key` (popup privat). Abis itu semua clone dibuka ulang satu per satu |
| Liat semua device + clone + preset + script sekaligus | `/overview` (kosongin device = semua device) |
| Banyak alarm logout sekaligus | Isi spreadsheet pakai kolom `DEVICE, USN, TANGGAL, JAM` (contoh `docs/alarm_import_template.csv`), export CSV, `/alarm import file:<csv>` → cek preview → Terapkan |
| Pasang APK (clone / executor) di device baru | Menu `13`: tempel link GoFile → pilih nomor APK → otomatis download + install |
| Mau logout otomatis jam tertentu / inject cookie dari Discord | `/alarm set clone:Clone2 date:25/10 time:12:00` (WIB, `daily:True` buat tiap hari; monitor harus jalan). `/cookie inject clone:Clone2` → isi cookie di popup privat (device harus online) |
| Logout manual malah di-rejoin lagi | Pakai **Menu 7 → 4 Logout akun clone** atau bot `/clone logout`: cookie dihapus + engine langsung tau clone itu udah logout, jadi ga di-rejoin. (Dibuka lagi ke layar login cuma kalau `relaunchNoLogin` nyala.) |
| Inject Cookie sukses tapi clone tetep logout | Liat blok **Kemungkinan penyebab** di bawah `[VERDICT]`. Biasanya proteksi lokasi Roblox (cookie diambil dari negara lain, misal device server Taiwan) → login manual di clone itu, atau ambil cookie dari login di jaringan device itu. Kalau app ga baca cookie WebView → bandingin versi Roblox antar device |
| `apt update` gagal / 404 | `termux-change-repo` → **Mirror group** → **Mirrors in Asia**, lalu ulangi |
| Reboot tapi clone tidak terbuka | `cat ~/rejoin/data/boot.log` — kosong/tidak ada = Termux:Boot belum aktif: tap ikonnya sekali, cek `su -c "dumpsys package com.termux.boot \| grep stopped="` harus `stopped=false` |
| Launch All kebuka barengan | Pastiin cuma 1 engine (Menu `1`/`5` nawarin stop engine boot). Abis Launch All, Menu `4` → Enter → paste ke chat. Baris `beres dalam ...s (alasan)` nunjukin kenapa tiap clone ga ditunggu |
| **Ada error apa pun** | Dari Discord: `/report device:<device>` → file report langsung dateng (ga perlu buka Termux). Dari Termux: Menu `4` → Enter (report lengkap, otomatis ke-copy) → paste ke chat. Menu rusak? `cd ~/rejoin && lua main.lua --report`. Copy ke clipboard paling lancar kalau app **Termux:API** + `pkg install termux-api` terpasang; tanpa itu dicoba lewat terminal, dan file-nya tetep ada di `/sdcard/Download/rejoin-report.txt` |
| Status / login aneh | `grep -E "\[LOGIN\]\|\[STATUS\]" ~/rejoin/data/rejoin.log \| tail -40` |
| Jendela floating tidak di grid | `grep WINDOW ~/rejoin/data/rejoin.log \| tail` (dibetulkan otomatis saat clone dibuka ulang) |
| Notif key tidak pernah muncul | `grep KEY ~/rejoin/data/rejoin.log` — harus ada baris `file license Delta: <path>`. Tidak ketemu → isi `deltaLicensePath` di `config/config.lua` |
| Heartbeat Delta tidak jalan | `ls /sdcard/Delta/Workspace/rejoin/` harus ada `hb_<username>.txt` setelah masuk game (Delta harus sudah di-key) |
| Terminal nyangkut / Ctrl+C tidak mempan | `stty sane` |
| Notification bar hilang (Redfinger) | `su -c "cmd statusbar expand-notifications"` |

*Note: Grant Root permissions when prompted.*
