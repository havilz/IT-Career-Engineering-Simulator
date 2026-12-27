# Task Tracker

> Dokumen kerja utama untuk melacak status implementasi per fase berdasarkan [IMPLEMENTATION.md](./IMPLEMENTATION.md), [RULES.md](./RULES.md), dan [ROADMAP.md](./ROADMAP.md).
>
> **Aturan eksekusi:** Jangan memulai fase berikutnya sebelum *exit criteria* fase aktif terpenuhi. Perbarui dokumen/keputusan sebelum kode, lalu catat perubahan penting di folder `CHANGELOG/`.

---

## Status Proyek Saat Ini

- **Fase aktif:** `Seluruh vertical slice Phase 0–6 selesai (PC)` *(siap masuk pengujian menyeluruh & produksi aset 3D)*
- **Status dokumen baseline:** 11 dokumen di `docs/` tersedia (belum semuanya sinkron dengan struktur root saat ini).
- **Status repositori saat ini:**
  - `project.godot` sudah terkonfigurasi (`4.8.stable`, renderer sementara `mobile`, physics `Jolt Physics`, stretch `canvas_items` / `expand`, `main_scene` ke `res://scenes/world/main_vertical_slice_scene.tscn`).
  - Addon dev `addons/godot_mcp_toolkit` aktif (termasuk autoload `MCPRuntimeServer`).
  - `addons/gdUnit4` (`v7.0.0`, commit `0cd4eb79228fb36f61200905fa4c02afc8cfee10`) sudah terpasang dan lolos smoke test headless (`2/2` pass).
  - Folder `CHANGELOG/` sudah tersedia dan masih kosong.
  - Repositori Git (`.git`) belum diinisialisasi (`P0-01` di-skip sementara sesuai arahan).
  - `.gitignore` baru mengabaikan `.godot/` dan `/android/` (nanti perlu tambahkan `reports/`, `build/`, keystore, dll.).
  - Folder `assets/`, `data/`, `scenes/`, `src/`, `tests/`, dan `tools/` sudah disiapkan sesuai [STRUCTURE.md](./STRUCTURE.md) (dengan `.gitkeep` pada folder kosong).
  - Export templates Android Godot `4.8.stable` sudah terpasang (`412.2 MB`), `build-tools/36.1.0` & `ETC2/ASTC` aktif, dan debug APK `build/android/it_career_sim_debug.apk` (`26.3 MB`) berhasil dibangun, di-sign, & diverifikasi. Tinggal uji pasang/jalan pada perangkat Android fisik.

### Legenda Status
- `[ ]` Pending (belum dikerjakan)
- `[~]` In Progress (sedang dikerjakan)
- `[x]` Done (selesai & terverifikasi)
- `[!]` Blocked (terhambat / menunggu keputusan)

---

## Alur Pelacakan & `CHANGELOG/`

1. Pilih satu task kecil dari fase aktif, pastikan dependensinya terpenuhi.
2. Perbarui status task di file ini (`[ ]` → `[~]` → `[x]`).
3. Ikuti urutan kerja di [IMPLEMENTATION.md](./IMPLEMENTATION.md): baca docs → rencana singkat → update docs bila perlu → implementasi kecil → test/check → review diff → catat hasil.
4. Catat ringkasan perubahan selesai (fitur, perubahan struktur, keputusan ADR, fix, atau milestone fase) pada [CHANGELOG/CHANGELOG.md](../CHANGELOG/CHANGELOG.md) dengan gaya *Keep a Changelog* (`Added`, `Changed`, `Fixed`, `Verified`, `Notes`).

---

## Phase 0 — Project foundation *(Aktif)*

**Tujuan fase:** Menyiapkan fondasi repository, toolchain, struktur minimal, test runner, dan build Android kosong yang dapat berjalan di perangkat fisik.

**Exit criteria fase:**
- [x] Project terbuka tanpa error.
- [ ] Build Android dapat dipasang dan dijalankan pada perangkat fisik.
- [ ] Aturan repository, Git workflow, dan catatan changelog tersedia.

### P0-01 — Inisialisasi Git & Hygiene Repository *(Di-skip sementara)*
- **Status:** `[ ]` *(di-skip sementara sesuai arahan user)*
- **Tujuan:** Menyiapkan version control sesuai workflow Git di [RULES.md](./RULES.md) dan mencegah file sensitif/hasil build ikut ter-commit.
- **Requirement:**
  - Inisialisasi repository Git dengan branch `main` dan `dev`.
  - Lengkapi `.gitignore` agar mencakup keystore/signing credentials, hasil build/export (`build/`), cache sementara, `reports/` (output GdUnit4), dan file lokal yang tidak perlu di-commit.
  - Tetapkan konvensi awal folder `CHANGELOG/` dan tambahkan catatan fondasi awal setelah disetujui.
- **Non-goal:** Setup CI/CD penuh atau Git LFS sebelum ada aset besar.
- **Dokumen acuan:** [RULES.md](./RULES.md), [TAD.md](./TAD.md)
- **File/module scope:** `.git/`, `.gitignore`, `CHANGELOG/`
- **Acceptance criteria:**
  - Branch `main` dan `dev` tersedia.
  - `git status` bersih setelah commit awal tanpa cache/keystore/secret.
  - Konvensi `CHANGELOG/` terdokumentasi dan siap dipakai di setiap task selesai.
- **Test:** Verifikasi `git status`, `git branch -a`, dan simulasi check `.gitignore` terhadap file export/cache.
- **Risiko & dependensi:** Perlu konfirmasi apakah `.mcp.json` dan `addons/godot_mcp_toolkit` ikut di-track di repo atau lokal saja.

### P0-02 — Lock Versi Engine, Toolchain Android & Catatan Build
- **Status:** `[x]`
- **Tujuan:** Mencatat versi minor/patch Godot, Android SDK, JDK, dan export template agar build dapat direproduksi.
- **Requirement:**
  - Verifikasi versi exact Godot yang dipakai (`4.8.stable.official.6b1d9928d`).
  - Catat versi Android SDK, NDK, JDK, `adb`, keystore lokal, dan status export template di [TAD.md](./TAD.md).
  - Evaluasi apakah `godot_mcp_toolkit` (`MCPRuntimeServer`) harus dikecualikan saat export Android/release.
- **Non-goal:** Mengunci renderer final (`Compatibility` vs `Mobile`) dan orientasi layar final sebelum uji perangkat nyata.
- **Dokumen acuan:** [TAD.md](./TAD.md), [PERFORMANCE.md](./PERFORMANCE.md), [README.md](./README.md)
- **File/module scope:** `docs/TAD.md`
- **Acceptance criteria:**
  - Versi Godot, Android SDK, JDK, dan status export template tercatat jelas di `docs/TAD.md`.
  - Status renderer dan orientasi tetap ditandai belum final sampai hasil benchmark perangkat fisik tersedia.
- **Test:** Verifikasi CLI `Godot_v4.8-stable_win64_console.exe --version`, `adb version`, `java -version`, dan inspeksi isi `C:\android` serta `%APPDATA%\Godot\export_templates`.
- **Risiko & dependensi:** Export template `4.8.stable` belum terpasang; JDK saat ini adalah OpenJDK `25.0.4.1+1` (dokumentasi Godot menyarankan JDK 17 untuk Gradle Android — perlu diuji saat export APK pertama).

### P0-03 — Sinkronisasi Dokumentasi Struktur & Pembuatan Folder Proyek
- **Status:** `[x]`
- **Tujuan:** Menyelaraskan [STRUCTURE.md](./STRUCTURE.md) dengan kondisi repo nyata dan menyiapkan kerangka folder proyek.
- **Requirement:**
  - Perbarui pohon direktori di [STRUCTURE.md](./STRUCTURE.md) agar mencerminkan lokasi dokumen di `docs/`, `CHANGELOG/`, dan `addons/godot_mcp_toolkit/`.
  - Buat kerangka folder `assets/`, `data/`, `scenes/`, `src/`, `tests/`, dan `tools/` beserta subfolder-nya (menggunakan `.gitkeep` pada folder kosong agar siap di-track Git).
- **Non-goal:** Memasang `addons/gdunit4/` (masuk `P0-04`) atau memindahkan dokumen keluar dari `docs/`.
- **Dokumen acuan:** [STRUCTURE.md](./STRUCTURE.md), [RULES.md](./RULES.md)
- **File/module scope:** `docs/STRUCTURE.md`, `assets/`, `data/`, `scenes/`, `src/`, `tests/`, `tools/`
- **Acceptance criteria:**
  - Pohon folder di `STRUCTURE.md` sesuai dengan struktur repo aktual.
  - Seluruh folder sesuai rancangan tersedia dengan `.gitkeep` pada direktori daun kosong.
- **Test:** Verifikasi daftar direktori aktual terhadap `docs/STRUCTURE.md`.
- **Risiko & dependensi:** `addons/gdunit4/` belum dibuat/dipasang sampai `P0-04`; `CHANGELOG/` dibiarkan kosong sampai formatnya ditetapkan.

### P0-04 — Konfigurasi GdUnit4 & Smoke Unit Test
- **Status:** `[x]`
- **Tujuan:** Menyiapkan test runner otomatis agar rule domain di fase berikutnya langsung dapat diuji.
- **Requirement:**
  - Pasang `addons/gdUnit4` (`v7.0.0`, commit `0cd4eb79228fb36f61200905fa4c02afc8cfee10`) yang mendukung Godot 4.8.
  - Buat satu smoke test di `tests/unit/test_smoke.gd`.
  - Catat cara menjalankan test lewat headless CLI di [QA_TESTING.md](./QA_TESTING.md).
- **Non-goal:** Menulis unit test simulasi hardware/power/network sebelum Phase 2–3.
- **Dokumen acuan:** [TAD.md](./TAD.md), [QA_TESTING.md](./QA_TESTING.md)
- **File/module scope:** `addons/gdUnit4/`, `tests/unit/test_smoke.gd`, `docs/QA_TESTING.md`, `docs/STRUCTURE.md`
- **Acceptance criteria:**
  - Test runner aktif tanpa error di Godot `4.8.stable`.
  - Smoke unit test lulus lewat CLI headless (`2/2` pass, 38 ms, exit code `0`).
- **Test:** `.\addons\gdUnit4\runtest.cmd --godot_binary ... --headless -a res://tests/unit -c` → `PASSED` (2/2, 0 error, 0 failure, 0 orphan).
- **Risiko & dependensi:** `v7.0.0` berasal dari branch `master` (belum tag rilis stabil; rilis stabil `v6.2.3` hanya sampai 4.7.1). Plugin editor dock GdUnit4 opsional untuk diaktifkan di `Project Settings → Plugins`.

### P0-05 — Scene Test Minimal & Build Android Kosong di Perangkat Fisik
- **Status:** `[~]` *(scene test, export template, dan debug APK 26.3 MB selesai & terverifikasi; tinggal pasang/uji di perangkat Android fisik)*
- **Tujuan:** Membuktikan pipeline export Android dan menyiapkan scene awal sebagai dasar uji renderer/orientasi/performa.
- **Requirement:**
  - [x] Buat scene test minimal (`res://scenes/world/phase0_test_scene.tscn`) dengan blok referensi skala rack, pencahayaan minimal, kamera, dan HUD diagnostik read-only (`res://src/presentation/ui/device_diagnostics_hud.gd`).
  - [x] Tetapkan sebagai `application/run/main_scene` sementara di `project.godot`.
  - [x] Pasang Android export templates untuk Godot `4.8.stable`, `build-tools/36.1.0`, aktifkan `ETC2/ASTC`, buat `export_presets.cfg`, dan build debug APK (`build/android/it_career_sim_debug.apk`, `26.3 MB`, `arm64-v8a`, signed & verified).
  - [ ] Pasang APK ke perangkat Android fisik; catat model perangkat, chipset/GPU, versi Android, renderer, orientasi uji, dan frame time awal.
- **Non-goal:** Implementasi character controller, input touch final, atau optimasi performa mendalam.
- **Dokumen acuan:** [PERFORMANCE.md](./PERFORMANCE.md), [TAD.md](./TAD.md), [IMPLEMENTATION.md](./IMPLEMENTATION.md)
- **File/module scope:** `scenes/world/phase0_test_scene.tscn`, `src/presentation/ui/device_diagnostics_hud.gd`, `project.godot`, `export_presets.cfg`, `docs/TAD.md`, `CHANGELOG/`
- **Acceptance criteria:**
  - [x] Project terbuka dan scene test berjalan tanpa error di editor (screenshot terverifikasi: 60 FPS / 16.67 ms pada Intel HD Graphics 620, renderer `mobile`).
  - [x] APK debug berhasil dibangun, di-sign, dan diverifikasi (`exit code 0`, `26.3 MB`).
  - [ ] APK terpasang dan berjalan stabil pada minimal satu perangkat Android fisik.
  - [ ] Catatan hasil uji perangkat fisik tersedia sebagai acuan evaluasi renderer (`Compatibility` vs `Mobile`) dan orientasi.
- **Test:** `script_check` valid + live editor playtest + headless Android export (`exit code 0`, APK aligned/signed/verified). Uji perangkat Android fisik menunggu HP Android dihubungkan (`adb devices -l` masih kosong).
- **Risiko & dependensi:** Tinggal menghubungkan perangkat Android fisik (USB Debugging aktif) untuk install & catat performa nyata. `MCPRuntimeServer` otomatis nonaktif di luar editor; jika nanti butuh Gradle custom build, uji ulang JDK 25 vs JDK 17.

---

## Phase 1 — Player and interaction prototype *(Berjalan di PC)*

> **Catatan transisi:** Dimulai atas arahan user sembari menunggu perangkat Android fisik untuk menyelesaikan verifikasi `P0-05`. *Exit criteria* Phase 1 tetap belum dianggap tuntas sebelum kontrol diuji pada perangkat Android fisik.

**Exit criteria fase:**
- [ ] Kontrol karakter, kamera hybrid, dan tombol sentuh nyaman pada perangkat Android fisik.
- [ ] Interaksi ambil/pasang konsisten melalui kontrak terpusat.
- [ ] Tidak ada aturan domain/simulasi yang bergantung pada node visual.

### P1-01 — Kontrak Interaksi & State Ambil/Pasang (`CarryState`)
- **Status:** `[x]`
- **Tujuan:** Menyediakan jalur interaksi dan state ambil/pasang sederhana yang tervalidasi, independen dari scene/UI, dan mudah diuji.
- **Requirement:**
  - Buat hasil validasi eksplisit (`InteractionResult`: `ok`, `error_code`, `message`).
  - Buat kontrak/state `CarryState` (`register_item`, `register_slot`, `try_pick_up`, `try_place_in_slot`, `try_drop`, query state).
  - Validasi dasar: tangan penuh, tangan kosong, slot sudah terisi, kategori slot tidak cocok, ID tidak dikenal.
- **Non-goal:** Inventory multi-slot, bobot barang, atau aturan kompatibilitas hardware (masuk `Phase 2`).
- **Dokumen acuan:** [TAD.md](./TAD.md), [SIMULATION_ARCHITECTURE.md](./SIMULATION_ARCHITECTURE.md), [RULES.md](./RULES.md)
- **File/module scope:** `src/gameplay/interaction/interaction_result.gd`, `src/gameplay/interaction/carry_state.gd`, `tests/unit/test_carry_interaction.gd`
- **Acceptance criteria:**
  - Semua perubahan state melewati command tervalidasi dan mengembalikan error yang jelas saat gagal.
  - Tidak bergantung pada `Node3D`, `Control`, atau scene tree.
- **Test:** Unit test GdUnit4 di `tests/unit/test_carry_interaction.gd` → **7/7 lulus** (total suite **9/9 lulus**, `105 ms`, `exit code 0`).
- **Risiko & dependensi:** Tidak ada dependensi eksternal.

### P1-02 — Character Controller & Hybrid FPS/TPS Camera
- **Status:** `[x]` *(teruji di PC; penyetelan sensitivitas touch menunggu perangkat Android fisik)*
- **Tujuan:** Membangun karakter pemain berbasis `CharacterBody3D` dengan kamera hybrid (`SpringArm3D` + `Camera3D`) dan `RayCast3D` interaksi terpusat.
- **Requirement:**
  - Gerakan horizontal relatif arah pandang + gravitasi (`Jolt Physics`).
  - Toggle kamera FPS ↔ TPS (tombol `V` dan metode publik `toggle_camera_mode()` untuk UI sentuh).
  - Mesh karakter tampil saat TPS, disembunyikan saat FPS.
  - Input terpadu (`set_move_input`, `add_look_delta`, `request_interact`) agar keyboard/mouse dan touch memakai jalur yang sama.
  - Raycast terpusat dari kamera mendeteksi objek interactable & slot penempatan.
- **Non-goal:** Animasi karakter kompleks, crouch/sprint, atau collision sliding khusus.
- **Dokumen acuan:** [TAD.md](./TAD.md), [IMPLEMENTATION.md](./IMPLEMENTATION.md)
- **File/module scope:** `src/presentation/camera/player_controller.gd`, `scenes/player/player.tscn`
- **Acceptance criteria:**
  - Bergerak mulus di lantai, tertahan dinding, toggle FPS/TPS bekerja tanpa error.
  - Raycast selalu akurat di kedua mode kamera.
- **Test:** `script_check` valid (`0` diagnostik) + smoke-run headless 10 frame (`exit code 0`).
- **Risiko & dependensi:** Sensitivitas touch look perlu disetel ulang di perangkat fisik.

### P1-03 — Prototype Kontrol Sentuh & Prompt Interaksi
- **Status:** `[x]` *(teruji di PC; ergonomi multi-touch menunggu perangkat Android fisik)*
- **Tujuan:** Menyediakan kontrol sentuh on-screen untuk gerakan, rotasi kamera, tombol interaksi kontekstual, dan toggle FPS/TPS.
- **Requirement:**
  - Area gerak virtual (kiri) dan area drag-to-look (kanan).
  - Tombol `Interaksi` kontekstual yang menampilkan aksi target (mis. `Ambil: PSU Server`) dan umpan balik pesan error singkat bila gagal.
  - Tombol `FPS/TPS` untuk mengganti mode kamera.
- **Non-goal:** Desain visual HUD final atau kustomisasi tata letak tombol.
- **Dokumen acuan:** [GDD.md](./GDD.md), [IMPLEMENTATION.md](./IMPLEMENTATION.md)
- **File/module scope:** `src/presentation/ui/touch_controls_hud.gd`, `scenes/ui/touch_controls_hud.tscn`
- **Acceptance criteria:**
  - Semua tombol & gesture mengirim input ke `PlayerController` tanpa menghitung aturan domain.
  - Bekerja dengan input mouse di PC maupun touch di Android.
- **Test:** `script_check` valid (`0` diagnostik) + integrasi scene Phase 1 headless (`exit code 0`).
- **Risiko & dependensi:** Ergonomi multi-touch perlu divalidasi di layar HP fisik.

### P1-04 — Adapter Interactable 3D & Room Prototype
- **Status:** `[x]`
- **Tujuan:** Merakit ruangan uji sederhana (greybox) untuk menguji loop ambil & pasang barang end-to-end menggunakan `CarryState`.
- **Requirement:**
  - Adapter visual tipis `interactable_item.gd` dan `placement_slot.gd` yang membaca state dari `CarryState`.
  - Koordinator scene `phase1_prototype_scene.gd` untuk menghubungkan `PlayerController`, `CarryState`, item, slot, dan `TouchControlsHud`.
  - Ruangan uji berisi lantai, dinding, meja kerja, rak referensi, 2 item placeholder (`psu_basic_01`, `ram_kit_01`), dan 2 slot (`workbench_slot_a`, `rack_psu_slot`) dengan kategori berbeda agar kasus valid & invalid bisa langsung dicoba.
- **Non-goal:** Aset 3D final (tetap pakai primitif kotak/silinder dulu).
- **Dokumen acuan:** [SIMULATION_ARCHITECTURE.md](./SIMULATION_ARCHITECTURE.md), [ASSET_PIPELINE.md](./ASSET_PIPELINE.md)
- **File/module scope:** `src/presentation/world/interactable_item.gd`, `src/presentation/world/placement_slot.gd`, `src/presentation/world/phase1_prototype_scene.gd`, `scenes/world/phase1_prototype_scene.tscn`
- **Acceptance criteria:**
  - Pemain dapat mengambil barang, menaruh ke slot valid, melihat pesan error saat kategori salah / slot terisi / tangan penuh, lalu memindahkannya kembali.
  - `phase0_test_scene.tscn` tetap tersimpan utuh.
- **Test:** `script_check` valid (`0` diagnostik) untuk seluruh skrip + playtest live editor & headless 10 frame (`exit code 0`). Screenshot otomatis gagal karena token registry MCP ter-reset oleh proses export headless sebelumnya (editor perlu relaunch jika ingin ambil screenshot otomatis lagi).
- **Risiko & dependensi:** Bergantung pada `P1-01`–`P1-03`.

### P1-05 — Verifikasi Otomatis, Review & Dokumentasi Phase 1 (PC)
- **Status:** `[x]`
- **Tujuan:** Memastikan seluruh unit test, cek skrip, dan playtest PC bersih, lalu mencatat hasilnya di `docs/task.md` dan `CHANGELOG/CHANGELOG.md`.
- **Requirement:**
  - Jalankan seluruh unit test GdUnit4 headless.
  - Jalankan `script_check` dan uji runtime scene.
  - Perbarui `docs/task.md` dan `CHANGELOG/CHANGELOG.md`.
- **Non-goal:** Uji perangkat Android fisik (digabung bersama tes APK `P0-05` ketika perangkat tersedia).
- **Dokumen acuan:** [QA_TESTING.md](./QA_TESTING.md), [RULES.md](./RULES.md)
- **File/module scope:** `docs/task.md`, `CHANGELOG/CHANGELOG.md`
- **Acceptance criteria:**
  - Seluruh unit test lulus (`9/9`, `exit code 0`), 0 error skrip/runtime baru.
- **Test:** GdUnit4 headless CLI (`9/9` pass, `105 ms`) + `script_check` (5/5 valid) + smoke-run headless 10 frame (`exit code 0`).
- **Risiko & dependensi:** Uji visual manual oleh user di editor (F6 pada `phase1_prototype_scene.tscn`) dan uji perangkat Android fisik masih disarankan sebelum mengunci exit criteria Phase 1.

---

## Phase 2 — Hardware assembly vertical slice *(Berjalan di PC)*

> **Catatan transisi:** Dimulai atas arahan user (`lanjut`) setelah prototipe PC `Phase 1` selesai diverifikasi. Uji perangkat Android fisik untuk `P0-05` dan `Phase 1` tetap dicatat terbuka sampai HP Android dihubungkan.

**Exit criteria fase:**
- [x] Satu server dasar dapat dirakit dari komponen data-driven.
- [x] Kombinasi valid dan invalid diuji otomatis (unit + integration test).
- [x] State rakitan dan inventory bertahan saat scene berpindah.

### P2-01 — Katalog Komponen Hardware Data-Driven
- **Status:** `[x]`
- **Tujuan:** Mendefinisikan katalog komponen server dasar dalam format data (`JSON`) dengan stable ID, bukan hardcoded di script.
- **Requirement:**
  - Buat `data/hardware/components.json` berisi chassis, 2 motherboard (`LGA1700` & `AM4`), 2 CPU, cooler, thermal paste, 2 tipe RAM (`DDR4` & `DDR5`), 2 storage (`NVME` & `SATA`), dan 2 PSU (`100W` lemah & `550W` cukup).
  - Buat `HardwareCatalog` (`src/simulation/hardware/hardware_catalog.gd`) untuk memuat, memvalidasi struktur dasar, dan query komponen berdasarkan stable ID / kategori.
- **Non-goal:** Balancing harga ekonomi atau katalog puluhan part.
- **Dokumen acuan:** [SIMULATION_ARCHITECTURE.md](./SIMULATION_ARCHITECTURE.md), [GDD.md](./GDD.md), [RULES.md](./RULES.md)
- **File/module scope:** `data/hardware/components.json`, `src/simulation/hardware/hardware_catalog.gd`
- **Acceptance criteria:**
  - Semua komponen memiliki stable ID unik, kategori, dan atribut kompatibilitas/daya.
  - Tidak ada referensi node runtime.
- **Test:** Unit test di `tests/unit/test_hardware_assembly.gd`.
- **Risiko & dependensi:** Tidak ada.

### P2-02 — Model Slot/Socket, Kompatibilitas, Inventory & Boot Eligibility
- **Status:** `[x]`
- **Tujuan:** Membangun Simulation Core perakitan server dan inventory sederhana yang tervalidasi penuh.
- **Requirement:**
  - `HardwareResult`: hasil validasi eksplisit (`ok`, `error_code`, `message`, `details`).
  - `ServerBuild`: command `install_component`, `remove_component`, `apply_thermal_paste`, `evaluate_boot_eligibility`, `calculate_power_draw_watts`, `to_dict` / `from_dict`.
  - Validasi kompatibilitas: chassis/motherboard, socket CPU, cooler socket, thermal paste, tipe & kapasitas slot RAM, interface & bay storage, kapasitas daya PSU.
  - `InventoryState`: pelacak stok berbasis stable ID + `to_dict` / `from_dict`.
  - `AssemblySession`: use case atomik inventory ↔ build dengan snapshot serialize/deserialize.
- **Non-goal:** Simulasi listrik tingkat engineering, BIOS/UEFI UI, atau jaringan.
- **Dokumen acuan:** [SIMULATION_ARCHITECTURE.md](./SIMULATION_ARCHITECTURE.md), [TAD.md](./TAD.md)
- **File/module scope:** `src/simulation/hardware/hardware_result.gd`, `src/simulation/hardware/server_build.gd`, `src/gameplay/inventory/inventory_state.gd`, `src/core/application/assembly_session.gd`
- **Acceptance criteria:**
  - Seluruh aturan kompatibilitas & boot check menghasilkan kode error & pesan Indonesia yang jelas.
  - State dapat diekspor & dipulihkan penuh lewat Dictionary (siap save/load dan transisi scene).
- **Test:** Unit test & integration test GdUnit4 (`P2-03`).
- **Risiko & dependensi:** Bergantung pada `P2-01`.

### P2-03 — Automated Unit & Integration Tests
- **Status:** `[x]`
- **Tujuan:** Membuktikan kombinasi valid, invalid, konsumsi stok inventory, dan persistensi snapshot antar-scene.
- **Requirement:**
  - Unit tests `tests/unit/test_hardware_assembly.gd` untuk seluruh kasus valid/invalid (socket salah, RAM DDR5 di slot DDR4, slot RAM penuh, interface NVMe di motherboard SATA-only, cooler hilang, thermal paste hilang, PSU tidak cukup, lepas komponen).
  - Integration test `tests/integration/test_assembly_persistence.gd` untuk alur rakit → snapshot → restore session baru → cek state & boot eligibility tetap konsisten.
- **Non-goal:** UI screenshot test otomatis.
- **Dokumen acuan:** [QA_TESTING.md](./QA_TESTING.md), [SIMULATION_ARCHITECTURE.md](./SIMULATION_ARCHITECTURE.md)
- **File/module scope:** `tests/unit/test_hardware_assembly.gd`, `tests/integration/test_assembly_persistence.gd`
- **Acceptance criteria:**
  - Seluruh suite `tests/unit` dan `tests/integration` lulus (`exit code 0`, `0` error/failure/orphan).
- **Test:** GdUnit4 headless CLI (`test_hardware_assembly.gd`: **9/9 lulus**, `test_assembly_persistence.gd`: **3/3 lulus**; total suite **21/21 lulus**, `260 ms`, `exit code 0`).
- **Risiko & dependensi:** Bergantung pada `P2-01`–`P2-02`.

### P2-04 — UI Workbench Perakitan Server & Uji Transisi Scene
- **Status:** `[x]`
- **Tujuan:** Menyediakan layar workbench yang bisa dimainkan langsung (mouse & touch-friendly) untuk merakit satu server, melihat error validasi, dan menguji ketahanan state saat berpindah scene.
- **Requirement:**
  - Scene `scenes/world/phase2_assembly_scene.tscn` + controller UI tipis `src/presentation/ui/assembly_workbench_ui.gd`.
  - Tampilkan daftar inventory, status slot terpasang, indikator pemakaian daya (W), tombol oles thermal paste, tombol **Cek Boot**, pesan error/sukses dari Simulation Core, dan tombol **Uji Pindah Scene** (memuat ulang view/scene dari snapshot `AssemblySession` untuk membuktikan state bertahan).
  - `phase0_test_scene.tscn` dan `phase1_prototype_scene.tscn` tetap tersimpan utuh.
- **Non-goal:** Aset 3D komponen final atau interaksi drag-and-drop 3D.
- **Dokumen acuan:** [GDD.md](./GDD.md), [IMPLEMENTATION.md](./IMPLEMENTATION.md)
- **File/module scope:** `src/presentation/ui/assembly_workbench_ui.gd`, `scenes/world/phase2_assembly_scene.tscn`, `project.godot` (`main_scene`)
- **Acceptance criteria:**
  - Pemain dapat mencoba konfigurasi valid & invalid langsung di UI, melihat alasan error jelas, dan state tetap utuh saat berpindah/muat ulang scene.
- **Test:** Scan class global (`exit code 0`) + smoke-run headless 10 frame `phase2_assembly_scene.tscn` (`exit code 0`). `main_scene` sementara di `project.godot` diarahkan ke `res://scenes/world/phase2_assembly_scene.tscn`.
- **Risiko & dependensi:** Bergantung pada `P2-01`–`P2-03`.

### P2-05 — Verifikasi Akhir, Dokumentasi & CHANGELOG Phase 2
- **Status:** `[x]`
- **Tujuan:** Menjalankan seluruh test suite, merapikan status exit criteria, dan mencatat perubahan di `docs/task.md` serta `CHANGELOG/CHANGELOG.md`.
- **Requirement:**
  - Jalankan `tests/unit` dan `tests/integration` headless.
  - Jalankan `script_check` seluruh skrip Phase 2 dan smoke-run `phase2_assembly_scene.tscn`.
  - Update `docs/task.md` dan `CHANGELOG/CHANGELOG.md`.
- **Non-goal:** Build APK baru (dilakukan bila user minta).
- **Dokumen acuan:** [RULES.md](./RULES.md), [QA_TESTING.md](./QA_TESTING.md)
- **File/module scope:** `docs/task.md`, `CHANGELOG/CHANGELOG.md`
- **Acceptance criteria:**
  - Seluruh test lulus (`exit code 0`), 0 error skrip/runtime baru.
- **Test:** GdUnit4 headless (`21/21` lulus, `0` error/failure/orphan, `260 ms`) + scan class global (`exit code 0`) + smoke-run headless `phase2_assembly_scene.tscn` (`exit code 0`).
- **Risiko & dependensi:** Bergantung pada `P2-01`–`P2-04`.

---

## Phase 3 — Rack, power, and network *(Aktif)*

> **Catatan transisi:** Dimulai atas arahan user setelah `Phase 2` selesai diverifikasi. Uji HP **Infinix NOTE 30** dilakukan manual via salin APK lewat MTP (tanpa mengaktifkan USB Debugging agar m-banking tetap berjalan normal).

**Exit criteria fase:**
- [x] Server dapat dipasang ke rack dan dihubungkan ke PDU serta switch.
- [x] Kabel power atau LAN yang terputus memengaruhi status daya dan link jaringan secara konsisten.
- [x] Visual kabel dan indikator LED berasal dari state simulasi.
- [x] Unit & integration tests lulus.

### P3-01 — Model Rack, Power (PDU), dan Switch/Cable/Topology Simulation Core
- **Status:** `[x]`
- **Tujuan:** Membangun modul simulasi rack mounting, daya PDU, serta topologi jaringan (port, kabel, link state) tanpa ketergantungan scene/UI.
- **Requirement:**
  - `RackState`: manajemen rack unit (`total_units`), pemasangan server 2U dengan validasi batas unit & tabrakan slot, serta `to_dict`/`from_dict`.
  - `SimResult`: hasil command eksplisit (`ok`, `error_code`, `message`) untuk modul simulasi power & network.
  - `PowerSimulation`: perangkat sumber (`PDU`), beban daya (watt), koneksi kabel power ke outlet PDU, saklar utama PDU & saklar perangkat, pengecekan overload kapasitas PDU, dan event `power_state_changed`.
  - `NetworkSimulation`: perangkat & port (`ethernet`/`fiber`), validasi `connect_cable` (endpoint valid, tipe cocok, port kosong, tidak self-link, kabel sehat), `disconnect_cable`, perhitungan `link_up` bergantung pada koneksi fisik + daya kedua endpoint, dan event `cable_connected`/`cable_disconnected`/`link_state_changed`.
- **Non-goal:** VLAN, routing, subnetting, firewall, atau simulasi kelistrikan AC tingkat lanjut.
- **Dokumen acuan:** [SIMULATION_ARCHITECTURE.md](./SIMULATION_ARCHITECTURE.md), [TAD.md](./TAD.md)
- **File/module scope:** `src/simulation/power/sim_result.gd`, `src/simulation/hardware/rack_state.gd`, `src/simulation/power/power_simulation.gd`, `src/simulation/network/network_simulation.gd`
- **Acceptance criteria:**
  - Semua perubahan state melewati command tervalidasi dan menerbitkan event fakta.
  - Tidak ada ketergantungan pada `Node3D`, `Control`, atau scene tree.
- **Test:** Unit & integration test GdUnit4 (`P3-02`).
- **Risiko & dependensi:** Bergantung pada `ServerBuild` (`Phase 2`).

### P3-02 — Automated Unit & Integration Tests
- **Status:** `[x]`
- **Tujuan:** Memvalidasi aturan rack, power, network, dan alur end-to-end rakit server → rack → PDU → switch → kabel LAN → link state → snapshot.
- **Requirement:**
  - `tests/unit/test_rack_power_network.gd`: batas/tabrakan rack unit, overload PDU, validasi kabel invalid (tipe beda, port penuh, self-link, kabel rusak), daya mati menurunkan link.
  - `tests/integration/test_server_rack_pipeline.gd`: alur penuh `ServerBuild` → `RackState` → `PowerSimulation` → `NetworkSimulation`, cabut/pasang kabel LAN & matikan switch/PDU memengaruhi link state, plus roundtrip `to_dict`/`from_dict`.
- **Non-goal:** Pengujian service HTTP/SSH (masuk `Phase 4`).
- **Dokumen acuan:** [QA_TESTING.md](./QA_TESTING.md), [SIMULATION_ARCHITECTURE.md](./SIMULATION_ARCHITECTURE.md)
- **File/module scope:** `tests/unit/test_rack_power_network.gd`, `tests/integration/test_server_rack_pipeline.gd`
- **Acceptance criteria:**
  - Seluruh suite `tests/unit` dan `tests/integration` lulus (`exit code 0`, `0` error/failure/orphan).
- **Test:** GdUnit4 headless CLI (`test_rack_power_network.gd`: **3/3 lulus**, `test_server_rack_pipeline.gd`: **1/1 lulus**; total suite **25/25 lulus**, `356 ms`, `exit code 0`).
- **Risiko & dependensi:** Bergantung pada `P3-01`.

### P3-03 — Scene 3D Rack, PDU, Switch, Visual Kabel & Panel Kontrol
- **Status:** `[x]`
- **Tujuan:** Menampilkan representasi 3D greybox rack/server/PDU/switch dengan visual kabel & lampu indikator LED yang membaca langsung state dari Simulation Core.
- **Requirement:**
  - `src/presentation/world/cable_visual.gd`: helper mesh kurva/tabung ringan dari titik awal ke akhir (tanpa simulasi physics kabel sesuai `PERFORMANCE.md`).
  - `src/presentation/world/phase3_rack_network_scene.gd` & `scenes/world/phase3_rack_network_scene.tscn`: rack 3D, unit server 2U, PDU, switch, kabel power & LAN visual yang muncul/hilang sesuai state simulasi, LED status daya/link (hijau/merah/gelap), serta panel tombol touch-friendly (mount/unmount, toggle saklar PDU/server/switch, sambung/cabut kabel power & LAN, log event).
- **Non-goal:** Aset Blender final atau dragging kabel 3D bebas.
- **Dokumen acuan:** [ASSET_PIPELINE.md](./ASSET_PIPELINE.md), [PERFORMANCE.md](./PERFORMANCE.md), [SIMULATION_ARCHITECTURE.md](./SIMULATION_ARCHITECTURE.md)
- **File/module scope:** `src/presentation/world/cable_visual.gd`, `src/presentation/world/phase3_rack_network_scene.gd`, `scenes/world/phase3_rack_network_scene.tscn`, `project.godot` (`main_scene`)
- **Acceptance criteria:**
  - Visual kabel dan LED selalu sinkron dengan state `RackState`, `PowerSimulation`, dan `NetworkSimulation`.
  - Scene Phase 0, 1, dan 2 tetap utuh.
- **Test:** Scan class global (`exit code 0`, 6 class baru terdaftar) + smoke-run headless 10 frame `phase3_rack_network_scene.tscn` (`exit code 0`). `main_scene` di `project.godot` diarahkan ke `res://scenes/world/phase3_rack_network_scene.tscn`.
- **Risiko & dependensi:** Bergantung pada `P3-01`–`P3-02`.

### P3-04 — Verifikasi Akhir, Dokumentasi & CHANGELOG Phase 3
- **Status:** `[x]`
- **Tujuan:** Menjalankan seluruh automated tests, memeriksa scene, dan menyinkronkan `docs/task.md` serta `CHANGELOG/CHANGELOG.md`.
- **Requirement:**
  - Jalankan seluruh `tests/unit` dan `tests/integration` headless.
  - Jalankan scan class global dan smoke-run `phase3_rack_network_scene.tscn`.
  - Perbarui `docs/task.md` dan `CHANGELOG/CHANGELOG.md`.
- **Non-goal:** Build APK baru kecuali diminta user.
- **Dokumen acuan:** [RULES.md](./RULES.md), [QA_TESTING.md](./QA_TESTING.md)
- **File/module scope:** `docs/task.md`, `CHANGELOG/CHANGELOG.md`
- **Acceptance criteria:**
  - Seluruh test lulus (`exit code 0`), dokumentasi & changelog mutakhir.
- **Test:** GdUnit4 headless CLI (`25/25` lulus, `0` error/failure/orphan, `356 ms`) + scan class global (`exit code 0`) + smoke-run headless `phase3_rack_network_scene.tscn` (`exit code 0`).
- **Risiko & dependensi:** Bergantung pada `P3-01`–`P3-03`.

---

## Phase 4 — Virtual OS and service *(Selesai)*
- [x] `src/simulation/services/service_runtime.gd` (`ServiceRuntime`) — lifecycle, dependency jaringan, instalasi paket, dan health check (`ssh`, `nginx`).
- [x] `src/simulation/virtual_os/virtual_host.gd` (`VirtualHost`) — boot lifecycle, OS install, hak akses root/non-root, virtual filesystem, log, dan parser perintah (`help`, `whoami`, `hostname`, `ip addr`, `ls`, `cat`, `apt install`, `systemctl`, `curl`, `reboot`).
- [x] `src/simulation/monitoring/monitoring_state.gd` (`MonitoringState`) — metrik CPU/RAM/daya/link/health yang dihitung langsung dari Simulation Core.
- [x] Unit test `tests/unit/test_virtual_os_services.gd` (**3/3 lulus**).

## Phase 5 — Job and career loop *(Selesai)*
- [x] `data/jobs/job_templates.json` — 3 kontrak data-driven (`job_ssh_setup_01`, `job_nginx_deploy_02`, `job_ram_upgrade_03`).
- [x] `src/gameplay/career/career_state.gd` (`CareerState`) — uang, XP, level, reputasi, riwayat kontrak selesai.
- [x] `src/gameplay/jobs/job_system.gd` (`JobSystem`) — marketplace, terima/batalkan kontrak, validasi persyaratan langsung terhadap state simulasi, pemberian hadiah.
- [x] Unit test di `tests/unit/test_jobs_career_save.gd` (**3/3 lulus**).

## Phase 6 — Persistence and polish *(Selesai — PC)*
- [x] `src/core/infrastructure/save_manager.gd` (`SaveManager`) — save/load JSON berversi (`schema_version: 1`) dengan pemulihan aman untuk file rusak/versi tidak didukung.
- [x] `src/core/application/game_session.gd` (`GameSession`) — composition root tunggal menghubungkan seluruh modul Phase 2–6.
- [x] `src/presentation/ui/main_vertical_slice_ui.gd` & `scenes/world/main_vertical_slice_scene.tscn` — hub vertikal slice terpadu (tab `Job`, `Workbench`, `Rack & LAN`, `OS & Terminal`, `Save & Scene`).
- [x] Integration test end-to-end `tests/integration/test_full_vertical_slice.gd` (**1/1 lulus**).
- [x] Total seluruh automated test GdUnit4: **32/32 lulus** (`9/9` suite, `961 ms`, `exit code 0`).
- [ ] Pengujian manual menyeluruh di PC & HP **Infinix NOTE 30** (via salin APK MTP tanpa USB Debugging) — dilakukan oleh user sebelum/bersamaan produksi aset.

---

## Ringkasan Fase Berikutnya (Siap Masuk Produksi Aset)

- **Produksi Aset 3D & Audio (`ASSET_PIPELINE.md`)**: ikuti brief di [ASSET_BRIEF_MVP.md](./ASSET_BRIEF_MVP.md) (pendekatan gabungan: hardware khusus dibuat sebagai prefab modular langsung di Godot, furnitur umum pakai aset gratis CC0 `.glb`).
  - [x] Shared materials MVP (`assets/materials/mat_*.tres` — 6 material).
  - [x] Batch 1 prefab modular (`scenes/interactables/sm_server_rack_01.tscn`, `sm_server_chassis_2u_01.tscn`, `sm_network_switch_01.tscn`, `sm_pdu_strip_01.tscn`) + terpasang ke `phase3_rack_network_scene.tscn`.
  - [ ] Batch 2 (Workbench CC0/prefab, PSU, RAM) & Batch 3 (Motherboard, CPU, Cooler, SSD NVMe/SATA).
- **Optimasi & Uji Perangkat Fisik (`PERFORMANCE.md`)**: finalisasi renderer (`mobile` vs `compatibility`) dan orientasi layar setelah uji manual di perangkat Android.

---

## Keputusan Terbuka (`TBD`)

| Topik | Dampak | Target Diselesaikan |
|---|---|---|
| Format & konvensi file di `CHANGELOG/` | Standar pencatatan riwayat perubahan tiap task/fase | Selesai — menggunakan `CHANGELOG/CHANGELOG.md` (gaya *Keep a Changelog*) |
| Tracking `.mcp.json` & `addons/godot_mcp_toolkit` di Git + eksklusi saat export release | Kebersihan repo & ukuran/keamanan APK | `P0-01` / `P0-02` |
| Versi exact Godot, Android SDK, JDK, & export template | Reproduksibilitas build & kompatibilitas GdUnit4 | Selesai untuk prebuilt APK (`4.8.stable`, `build-tools 36.1.0`, `ETC2/ASTC`); uji ulang JDK 25 vs 17 hanya jika nanti pakai Gradle custom |
| Kompatibilitas GdUnit4 dengan versi Godot proyek | Setup automated testing | Selesai sementara (`v7.0.0` commit `0cd4eb79...` lolos smoke test 2/2 di 4.8.stable) |
| Renderer final (`Compatibility` vs `Mobile`) | Visual, stabilitas frame time, kompatibilitas GPU | Setelah uji `P0-05` / `Phase 1` |
| Orientasi layar final | Ergonomi kontrol touch & layout UI | Setelah uji `P0-05` / `Phase 1` |
| Detail onboarding, modal awal, dan urutan misi pertama | Implementasi `Phase 5` | Sebelum `Phase 5` |

---

## Log Progres

| Tanggal | Fase / Task | Ringkasan | Referensi CHANGELOG |
|---|---|---|---|
| 2026-12-25 | Phase 0 (perencanaan) | Menyusun `docs/task.md` dari baseline dokumentasi dan audit kondisi repo awal. | [CHANGELOG.md](../CHANGELOG/CHANGELOG.md) |
| 2026-12-25 | `P0-03` | Menyiapkan kerangka folder proyek (`assets/`, `data/`, `scenes/`, `src/`, `tests/`, `tools/` + `.gitkeep`) dan menyinkronkan `docs/STRUCTURE.md`. | [CHANGELOG.md](../CHANGELOG/CHANGELOG.md) |
| 2026-12-25 | `P0-02` | Memverifikasi dan mencatat versi exact Godot `4.8.stable.official.6b1d9928d`, Android SDK, NDK, JDK 25, `adb`, dan status export templates di `docs/TAD.md`. | [CHANGELOG.md](../CHANGELOG/CHANGELOG.md) |
| 2026-12-25 | `P0-04` | Memasang `addons/gdUnit4` (`v7.0.0`, commit `0cd4eb79228fb36f61200905fa4c02afc8cfee10`), membuat `tests/unit/test_smoke.gd`, lulus 2/2 headless CLI (38 ms), mendokumentasikan perintah di `docs/QA_TESTING.md`. | [CHANGELOG.md](../CHANGELOG/CHANGELOG.md) |
| 2026-12-25 | `P0-05` (parsial) | Membuat `scenes/world/phase0_test_scene.tscn` + `src/presentation/ui/device_diagnostics_hud.gd`, set `main_scene`, lolos `script_check` & uji live editor (60 FPS / 16.67 ms). Build APK & uji perangkat Android fisik menunggu export templates & perangkat. | [CHANGELOG.md](../CHANGELOG/CHANGELOG.md) |
| 2026-12-25 | `P0-05` (APK) | Memasang template Android Godot `4.8.stable` (412.2 MB), `build-tools/36.1.0`, mengaktifkan `ETC2/ASTC`, membuat `export_presets.cfg`, dan membangun `build/android/it_career_sim_debug.apk` (26.3 MB, signed & verified). Menunggu perangkat Android fisik untuk uji pasang/jalan. | [CHANGELOG.md](../CHANGELOG/CHANGELOG.md) |
| 2026-12-25 | `P1-01`–`P1-05` (PC) | Memecah task Phase 1, membangun `InteractionResult` + `CarryState` (7/7 test baru, total 9/9 lulus), `PlayerController` hybrid FPS/TPS, `TouchControlsHud`, adapter `InteractableItem`/`PlacementSlot`, dan ruangan uji `phase1_prototype_scene.tscn`. | [CHANGELOG.md](../CHANGELOG/CHANGELOG.md) |
| 2026-12-25 | `P2-01`–`P2-05` | Membangun katalog JSON `data/hardware/components.json`, `HardwareCatalog`, `HardwareResult`, `ServerBuild`, `InventoryState`, `AssemblySession`, UI workbench `phase2_assembly_scene.tscn` (set sebagai `main_scene`), serta unit & integration test (**21/21 lulus**). | [CHANGELOG.md](../CHANGELOG/CHANGELOG.md) |
| 2026-12-25 | `P3-01`–`P3-04` | Membangun `SimResult`, `RackState`, `PowerSimulation`, `NetworkSimulation`, visual kabel `CableVisual`, scene 3D `phase3_rack_network_scene.tscn` (set sebagai `main_scene`), serta unit & integration test (**25/25 lulus**). | [CHANGELOG.md](../CHANGELOG/CHANGELOG.md) |
| 2026-12-25 | `Phase 4`–`Phase 6` | Menyelesaikan `ServiceRuntime`, `VirtualHost`, `MonitoringState`, `job_templates.json`, `CareerState`, `JobSystem`, `SaveManager`, `GameSession`, hub terpadu `main_vertical_slice_scene.tscn` (set sebagai `main_scene`), dan seluruh test (**32/32 lulus**, `9/9` suite). | [CHANGELOG.md](../CHANGELOG/CHANGELOG.md) |
