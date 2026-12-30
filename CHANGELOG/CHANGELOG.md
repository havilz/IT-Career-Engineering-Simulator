# Changelog

Catatan perubahan proyek **IT Career & Engineering Simulator** per tanggal dan fase.
Format mengikuti gaya *Keep a Changelog* (`Added`, `Changed`, `Fixed`, `Verified`, `Notes`).

---

## [Unreleased] — Phase 4–6: Virtual OS, Jobs/Career, Persistence & Vertical Slice Hub

### 2026-12-29

#### Added
- **Aset kabel untuk world:** menambahkan prefab terpisah untuk kabel LAN RJ45 dan kabel daya C13–C14, memakai model konektor serta controller kabel dari folder aset masing-masing. Keduanya muncul sebagai benda yang bisa dipungut dan ditaruh di `scenes/world/world.tscn`; tidak ada sambungan port atau perubahan simulasi daya/jaringan.
- **Varian rak 42U:** satu GLB mendukung `CABINET` dan `OPEN_RACK`. Varian open rack menyembunyikan pintu, gagang, dan panel samping; memakai collision tipis untuk rangka. Panel samping cabinet dibuat permanen dan tidak lagi punya area/aksi interaksi.
- **State pintu rack:** state disederhanakan ke `LOCKED`, `CLOSED`, dan `OPEN`; gagang mengganti kunci, sedangkan daun pintu membuka/menutup. Front dan rear tetap berdiri sendiri, dengan area bidik yang mengikuti bagian bergerak.
- **Zoom tampilan rack:** tombol interaksi membuka kamera ortografik sementara ke sisi rack yang menghadap karakter, tanpa mengubah pintu. Tampilan cabinet beralih antara seluruh rack dan jendela sekitar 12U; panel U1–U42 menggeser jendela, tombol sisi memutar depan/belakang, dan pintu menyembunyikan daun setelah animasi buka selesai. Selama zoom, karakter dan HUD dunia berhenti/sembunyi; `Kembali` memulihkan kamera serta state pintu.

### 2026-12-28

#### Changed
- **Model karakter player:** `scenes/characters/player.tscn` sekarang memakai `assets/models/human/male.glb`; model GLB lama dihapus dari folder aset. Node `Model`, collision, kamera isometrik, `HoldAnchor`, dan script `assets/models/human/character_controller.gd` dipertahankan. Nama animasi pada GLB cocok dengan animasi yang sudah dipakai controller (`idle`, `walk`, `run`, `sit_floor`, `sit_chair`). README aset terbaru disalin ke `assets/models/human/README.md` dan nama file disesuaikan.
- **Kontrol analog mobile:** analog kiri menggerakkan karakter, analog kanan mengatur arah hadap dan menggeser ghost penempatan secara bebas saat membawa objek. Tombol aksi statis lama dan panel pemilihan rack tetap disembunyikan.
- **Aksi kontekstual mobile:** tombol **Ambil**, **Taruh**, **Interaksi**, **Pasang**, dan **Batal** muncul sesuai target serta state tangan/rack. Batal mengembalikan objek ke parent dan transform asal, termasuk slot rack asal.
- **Panel objek sekitar mobile:** menu **Di Sekitar** menampilkan objek interactable dalam jangkauan yang tidak terhalang collision, memberi highlight hijau pada pilihan, dan menampilkan **Ambil**, **Nyalakan/Matikan**, atau **Periksa** sesuai jenis serta state objek. Aksi ambil memakai batas satu objek di tangan; tombol Ambil sementara di HUD untuk objek luar rack dihapus.

### 2026-12-27

#### Changed
- **Controller, animasi, dan kamera player:** `scenes/characters/player.tscn` memakai model karakter sebelumnya dan `assets/models/human/character_controller.gd` sebagai script aktif. Controller menjaga API interaksi/touch game dan memutar animasi `idle`, `walk`, `run`, `sit_floor`, serta `sit_chair`. Kamera FPP/TPP diganti dengan sudut isometrik tetap. Placeholder LAN dilepas dari `world.tscn`.

### 2026-12-26

#### Changed
- **Switch scene:** `scenes/interactables/sm_network_switch_01.tscn` kini memakai model GLB Cisco Catalyst C1000-8T-2G-L dari `assets/models/Cisco_Catalyst_C1000-8T-2G-L/`. Posisi LED bantu, titik LAN, dan titik kabel power di scene rack diselaraskan dengan koordinat dari README/model.
- **Dokumentasi aset switch:** README aset dibaca. Model berukuran `268 × 185 × 44 mm`, depan menghadap `+Z`, root scale `0,001`, serta menyediakan node soket port dan LED bernama.

### 2026-12-25

#### Added
- **Aset 3D MVP — Integrasi GLB PDU Buatan User (`PDU_Rack_1U_8xC13.glb`):**
  - `assets/models/pdu_rack_1u/PDU_Rack_1U_8xC13.glb` (`388 KB` + 14 tekstur label PNG): dirapikan ke subfolder sendiri & diimpor ke Godot `4.8` tanpa error.
  - `src/presentation/world/pdu_1u_controller.gd` (`Pdu1uController`): kontroler GDScript untuk menggerakkan LED daya, peringatan, gangguan, `LCD_PowerOff_Shutter`, dan layar 3 digit 7-segment langsung dari kode game.
  - `scenes/interactables/sm_pdu_strip_01.tscn`: memakai `PDU_Rack_1U_8xC13.glb` + `Pdu1uController`.
  - `scenes/world/asset_preview_pdu.tscn` & `src/presentation/world/pdu_preview_ui.gd`: preview 360° interaktif dengan tombol **Daya ON/OFF**, **Peringatan**, **Gangguan**, dan **-5V / +5V**.
- **Aset 3D MVP — Redesign PDU Horizontal 1U (`SM_PDU_Strip_01`):**
  - `src/presentation/world/pdu_1u_builder.gd` (`@tool`) & `scenes/interactables/sm_pdu_strip_01.tscn`: diubah menjadi PDU *1U Horizontal Rackmount* (mengacu referensi user) dengan 8 lubang colokan **IEC C13** cekung + 3 slot pin logam & label angka `1–8`, inlet **IEC C14** kiri dengan **kabel power melengkung + colokan 3-pin**, layar meter digital Ampere (`08`), tombol bulat, 2 port manajemen, badge merek `ITX`, serta telinga rack + baut.
  - `scenes/world/asset_preview_pdu.tscn`: disesuaikan untuk framing horizontal close-up di atas meja studio.
- **Aset 3D MVP — Upgrade PDU (`SM_PDU_Strip_01` Vertical 6-Outlet):**
  - `scenes/interactables/sm_pdu_strip_01.tscn`: ditingkatkan menjadi PDU vertikal 6 outlet dengan trim samping aluminium, bracket mounting atas/bawah, saklar utama merah (*master breaker*), gland kabel bawah, dan 3 pin logam (L/N/Ground) di tiap outlet.
  - `scenes/world/asset_preview_pdu.tscn`: scene preview turntable 360° terpisah.
- **Aset 3D MVP — Upgrade Rak Awal (`SM_ServerRack_01` Open Frame 4-Post 12U):**
  - `scenes/interactables/sm_server_rack_01.tscn`: ditingkatkan menjadi rak *Open Frame 4-Post 12U* berdiri sendiri (tanpa server/switch/PDU) dengan 4 tiang, rangka dasar & atas terbuka, 4 rel aluminium, penyangga samping/belakang, jalur kabel vertikal belakang, kaki karet, dan 12 pasang penanda slot `U1`–`U12`.
  - `src/presentation/world/asset_orbit_preview.gd` & `scenes/world/asset_preview_rack.tscn`: scene preview turntable 360° (geser mouse / touch untuk putar, scroll untuk zoom) agar aset bisa diperiksa terpisah.
- **Aset 3D MVP — Batch 1 (Prefab Modular Godot + Shared Materials):**
  - `assets/materials/`: menambahkan 6 shared material (`mat_metal_dark.tres`, `mat_metal_server.tres`, `mat_metal_light.tres`, `mat_pdu_accent.tres`, `mat_plastic_black.tres`, `mat_port_metal.tres`).
  - `scenes/interactables/`: menambahkan 4 prefab low-poly modular (`sm_server_rack_01.tscn`, `sm_server_chassis_2u_01.tscn`, `sm_network_switch_01.tscn`, `sm_pdu_strip_01.tscn`).
  - `scenes/world/phase3_rack_network_scene.tscn`: mengganti seluruh blok greybox rack, server 2U, switch, dan PDU dengan instance prefab Batch 1 serta menyelaraskan posisi port kabel & LED.
- `docs/ASSET_BRIEF_MVP.md`: menyusun brief aset 3D MVP (standar skala/orientasi/export GLB, daftar 8 shared materials `MAT_*`, Batch 1–3 dengan ukuran meter, pivot, target tris, titik sambungan, dan checklist QC).
- **Phase 4 — Virtual OS, Services & Monitoring:**
  - `src/simulation/services/service_runtime.gd` (`ServiceRuntime`): manajemen lifecycle (`stopped`/`running`/`degraded`), instalasi paket (`ssh`, `nginx`), dependency jaringan & daya host, serta health check.
  - `src/simulation/virtual_os/virtual_host.gd` (`VirtualHost`): boot lifecycle, instalasi OS, abstraksi hak akses root/non-root, virtual filesystem, syslog, dan command parser tervalidasi (`help`, `whoami`, `hostname`, `ip addr`, `ls`, `cat`, `apt install`, `systemctl`, `curl`, `reboot`).
  - `src/simulation/monitoring/monitoring_state.gd` (`MonitoringState`): perhitungan metrik CPU, RAM, daya, status link, dan kesehatan service langsung dari Simulation Core.
  - `tests/unit/test_virtual_os_services.gd`: 3 unit test GdUnit4.
- **Phase 5 — Job & Career Loop:**
  - `data/jobs/job_templates.json`: 3 kontrak data-driven (`job_ssh_setup_01`, `job_nginx_deploy_02`, `job_ram_upgrade_03`).
  - `src/gameplay/career/career_state.gd` (`CareerState`): uang, XP, level, reputasi, dan riwayat kontrak selesai.
  - `src/gameplay/jobs/job_system.gd` (`JobSystem`): marketplace kontrak, validasi persyaratan langsung terhadap state simulasi, serta penyelesaian & pemberian hadiah.
- **Phase 6 — Persistence & Unified Vertical Slice Hub:**
  - `src/core/infrastructure/save_manager.gd` (`SaveManager`): save/load JSON berversi (`schema_version: 1`) dengan validasi & penanganan aman file rusak/versi tidak didukung.
  - `src/core/application/game_session.gd` (`GameSession`): composition root terpadu untuk seluruh alur single-player Server Technician.
  - `src/presentation/ui/main_vertical_slice_ui.gd` & `scenes/world/main_vertical_slice_scene.tscn`: antarmuka terpadu dengan tab `Job`, `Workbench`, `Rack & LAN`, `OS & Terminal`, serta `Save & Scene` (dilengkapi tombol cepat ke scene Phase 0, 1, dan 3).
  - `tests/unit/test_jobs_career_save.gd` (3 unit test) & `tests/integration/test_full_vertical_slice.gd` (1 integration test end-to-end).

#### Changed
- `project.godot`: memindahkan `application/run/main_scene` ke `res://scenes/world/main_vertical_slice_scene.tscn`.
- `docs/task.md`: menandai Phase 4–6 selesai (PC) dan membuka jalur produksi aset 3D (`ASSET_PIPELINE.md`).
- `docs/QA_TESTING.md`: menambahkan seluruh daftar test suite Phase 4–6.

#### Verified
- Scan class global Godot (`--headless --editor --quit`): **berhasil** (`exit code 0`, 8 class baru terdaftar).
- Seluruh automated test GdUnit4 headless (`runtest.cmd --headless -a res://tests/unit -a res://tests/integration -c`): **32/32 lulus** (`9/9` suite, `0` error/failure/flaky/skipped/orphan, `961 ms`, `exit code 0`).
- Smoke-run headless `main_vertical_slice_scene.tscn` (10 frame): **lulus** (`exit code 0`).

#### Notes & Pending
- Seluruh sistem gameplay & simulasi vertical slice (`Phase 0`–`Phase 6`) selesai pada level PC.
- Pengujian manual menyeluruh di PC & HP **Infinix NOTE 30** (via MTP tanpa USB Debugging) dilakukan oleh user sebelum/bersamaan produksi aset.
- APK `build/android/it_career_sim_debug.apk` masih versi `0.2.0-phase2`; perlu dibangun ulang bila ingin menguji seluruh hub `Phase 0–6` langsung di HP.

---

## [Unreleased] — Phase 3: Rack, power, and network

### 2026-12-25

#### Added
- Memecah rincian task `Phase 3` (`P3-01`–`P3-04`) pada [docs/task.md](../docs/task.md).
- `src/simulation/power/sim_result.gd` (`SimResult`): objek hasil validasi eksplisit untuk simulasi rack, power, dan network.
- `src/simulation/hardware/rack_state.gd` (`RackState`): model pemasangan rack unit (U) dengan validasi batas, tabrakan slot, duplikasi perangkat, serta `to_dict`/`from_dict`.
- `src/simulation/power/power_simulation.gd` (`PowerSimulation`): model PDU, outlet, kabel power, saklar utama PDU & perangkat, proteksi overload watt, alasan status daya, event `power_state_changed`/`topology_changed`, serta `to_dict`/`from_dict`.
- `src/simulation/network/network_simulation.gd` (`NetworkSimulation`): model port (`ethernet`/`fiber`), validasi kabel (self-link, tipe port, port penuh, kondisi kabel), perhitungan `link_up` bergantung pada koneksi + kondisi kabel + daya kedua endpoint, event `cable_connected`/`cable_disconnected`/`link_state_changed`, serta `to_dict`/`from_dict`.
- `src/presentation/world/cable_visual.gd` (`CableVisual`): generator mesh kabel melengkung ringan berbasis `SurfaceTool` tanpa simulasi physics.
- `src/presentation/world/phase3_rack_network_scene.gd` & `scenes/world/phase3_rack_network_scene.tscn`: scene 3D interaktif rack, server 2U, switch, PDU, kabel visual power/LAN, indikator LED status daya/link, dan panel tombol kontrol touch-friendly.
- `tests/unit/test_rack_power_network.gd`: 3 unit test GdUnit4 (`RackState`, overload `PowerSimulation`, validasi kabel & kesehatan link `NetworkSimulation`).
- `tests/integration/test_server_rack_pipeline.gd`: 1 integration test end-to-end `ServerBuild` → `RackState` → `PowerSimulation` → `NetworkSimulation` + cabut/pasang kabel + matikan/nyalakan PDU + roundtrip snapshot JSON.

#### Changed
- `project.godot`: memindahkan `application/run/main_scene` ke `res://scenes/world/phase3_rack_network_scene.tscn` (`phase0`, `phase1`, dan `phase2` tetap tersimpan).
- `docs/QA_TESTING.md`: menambahkan daftar test suite Phase 3.

#### Verified
- Scan class global Godot (`--headless --editor --quit`): **berhasil** (`exit code 0`, 6 class baru terdaftar).
- Unit & integration test GdUnit4 headless (`runtest.cmd --headless -a res://tests/unit -a res://tests/integration -c`): **25/25 lulus** (`6/6` suite, `0` error/failure/flaky/skipped/orphan, `356 ms`, `exit code 0`).
- Smoke-run headless `phase3_rack_network_scene.tscn` (10 frame): **lulus** (`exit code 0`).

#### Notes & Pending
- Uji manual di **Infinix NOTE 30** dilakukan via salin APK lewat MTP (tanpa mengaktifkan USB Debugging agar aplikasi m-banking tetap berjalan normal).
- Pengujian visual manual `phase3_rack_network_scene.tscn` di editor (F5) belum dilakukan oleh user.
- APK `build/android/it_career_sim_debug.apk` saat ini masih versi `0.2.0-phase2`; bangun ulang kapan pun siap dites di HP.

---

## [Unreleased] — Phase 2: Hardware assembly vertical slice

### 2026-12-25

#### Added
- Memecah rincian task `Phase 2` (`P2-01`–`P2-05`) pada [docs/task.md](../docs/task.md).
- `data/hardware/components.json`: katalog data-driven komponen server (chassis 2U, motherboard LGA1700 & AM4/SATA-only, 2 CPU, cooler, thermal paste, RAM DDR4 & DDR5, SSD NVMe & SATA, PSU 100W & 550W) dengan `schema_version: 1` dan stable ID.
- `src/simulation/hardware/hardware_result.gd` (`HardwareResult`): hasil validasi eksplisit (`ok`, `error_code`, `message`, `details`).
- `src/simulation/hardware/hardware_catalog.gd` (`HardwareCatalog`): loader dan validator katalog JSON tanpa ketergantungan scene/UI.
- `src/simulation/hardware/server_build.gd` (`ServerBuild`): aturan perakitan server (form factor, socket CPU & cooler, thermal paste, tipe & slot RAM, interface & bay storage, kapasitas daya PSU, urutan dependency saat melepas komponen, evaluasi boot eligibility, dan serialize/deserialize `to_dict`/`from_dict`).
- `src/gameplay/inventory/inventory_state.gd` (`InventoryState`): pelacak stok berbasis stable ID dengan `to_dict`/`from_dict`.
- `src/core/application/assembly_session.gd` (`AssemblySession`): coordinator atomik inventory ↔ `ServerBuild` (gagal pasang tidak mengurangi stok) dengan snapshot serialization.
- `src/presentation/ui/assembly_workbench_ui.gd` & `scenes/world/phase2_assembly_scene.tscn`: UI workbench interaktif (daftar inventory, slot terpasang, tombol lepas, indikator daya W & RAM GB, tombol **Cek Boot Server**, **Uji Pindah / Reload Scene** via snapshot `user://phase2_session_snapshot.json`, dan **Reset Workbench**).
- `tests/unit/test_hardware_assembly.gd`: 9 unit test GdUnit4 untuk katalog, perakitan valid, socket/RAM/storage tidak cocok, slot RAM penuh, thermal paste/cooler hilang, PSU kurang daya, dan urutan lepas komponen.
- `tests/integration/test_assembly_persistence.gd`: 3 integration test GdUnit4 untuk roundtrip snapshot JSON, gagal pasang tidak mengonsumsi stok, dan lepas komponen mengembalikan stok ke inventory.

#### Changed
- `export_presets.cfg`: menambahkan `include_filter="*.json"` agar `data/hardware/components.json` ikut terpaket di APK, serta menaikkan `version/code=2` dan `version/name="0.2.0-phase2"`.
- `project.godot`: memindahkan `application/run/main_scene` ke `res://scenes/world/phase2_assembly_scene.tscn` agar tombol **Play (F5)** langsung membuka workbench Phase 2 (`phase0_test_scene.tscn` dan `phase1_prototype_scene.tscn` tetap tersimpan).
- `docs/QA_TESTING.md`: memperbarui perintah CLI GdUnit4 untuk mencakup `tests/unit` dan `tests/integration` beserta daftar suite saat ini.

#### Verified
- Scan class global Godot (`--headless --editor --quit`): **berhasil** (`exit code 0`, seluruh 6 class baru terdaftar).
- Unit & integration test GdUnit4 headless (`runtest.cmd --headless -a res://tests/unit -a res://tests/integration -c`): **21/21 lulus** (`4/4` suite, `0` error/failure/flaky/skipped/orphan, `260 ms`, `exit code 0`).
- Smoke-run headless `phase2_assembly_scene.tscn` (10 frame): **lulus** (`exit code 0`).
- Rebuild APK debug (`build/android/it_career_sim_debug.apk`, `26.37 MB`, `v0.2.0-phase2`): **berhasil** (`exit code 0`, signed & verified); isi APK terverifikasi memuat `assets/data/hardware/components.json` (`2512 bytes`) dan seluruh scene Phase 0/1/2.

#### Notes & Pending
- Pengujian visual & interaksi manual `phase2_assembly_scene.tscn` di editor (F5) belum dijalankan oleh user.
- `P0-01` (Git & `.gitignore`) masih ditunda sementara; uji perangkat Android fisik untuk `P0-05` & `Phase 1` masih terbuka menunggu HP Android dihubungkan.
- Integrasi 3D antara `phase1_prototype_scene.tscn` dan `ServerBuild`/`AssemblySession` bisa dilakukan saat transisi menuju `Phase 3 — Rack, power, and network`.

---

## [Unreleased] — Phase 1: Player and interaction prototype (PC)

### 2026-12-25

#### Added
- Memecah rincian task `Phase 1` (`P1-01`–`P1-05`) pada [docs/task.md](../docs/task.md).
- `src/gameplay/interaction/interaction_result.gd` (`InteractionResult`): objek hasil validasi eksplisit (`ok`, `error_code`, `message`).
- `src/gameplay/interaction/carry_state.gd` (`CarryState`): state & aturan ambil/pasang/taruh barang yang tervalidasi tanpa ketergantungan scene/UI.
- `tests/unit/test_carry_interaction.gd`: 7 unit test GdUnit4 untuk kasus valid & invalid `CarryState`.
- `src/presentation/camera/player_controller.gd` & `scenes/player/player.tscn`: karakter `CharacterBody3D`, kamera hybrid FPS/TPS (`SpringArm3D` + `Camera3D`), `RayCast3D` terpusat, serta jalur input terpadu keyboard/mouse & touch.
- `src/presentation/ui/touch_controls_hud.gd` & `scenes/ui/touch_controls_hud.tscn`: pad gerak virtual, area drag-to-look, tombol `Interaksi`, `Taruh`, `Lompat`, `Kamera (FPS/TPS)`, prompt target, dan pesan feedback error/sukses.
- `src/presentation/world/interactable_item.gd`, `src/presentation/world/placement_slot.gd`, `src/presentation/world/phase1_prototype_scene.gd`, & `scenes/world/phase1_prototype_scene.tscn`: ruangan uji greybox dengan meja kerja, rak referensi, 2 barang placeholder (`psu_basic_01`, `ram_kit_01`), dan 2 slot (`workbench_slot_a`, `rack_psu_slot`).

#### Verified
- Unit test GdUnit4 headless (`runtest.cmd --headless -a res://tests/unit -c`): **9/9 lulus** (`105 ms`, `0` error/failure/orphan, `exit code 0`).
- `script_check` seluruh skrip Phase 1 (`player_controller.gd`, `touch_controls_hud.gd`, `interactable_item.gd`, `placement_slot.gd`, `phase1_prototype_scene.gd`): valid (`0` diagnostik).
- Smoke-run headless `phase1_prototype_scene.tscn` (10 frame): **lulus** (`exit code 0`, tanpa error/warning baru).

#### Changed
- `project.godot`: memindahkan `application/run/main_scene` dari `phase0_test_scene.tscn` ke `res://scenes/world/phase1_prototype_scene.tscn` agar tombol **Play (F5)** langsung membuka prototipe Phase 1 (`phase0_test_scene.tscn` tetap tersimpan).

#### Notes & Pending
- `phase0_test_scene.tscn` tetap disimpan utuh untuk keperluan benchmark dasar.
- Pengambilan screenshot otomatis runtime sempat gagal (`AUTH_FAILED`) karena token registry MCP ter-reset saat proses export headless sebelumnya; buka ulang editor bila ingin mengambil screenshot otomatis via MCP.
- Uji kontrol & ergonomi layar sentuh pada perangkat Android fisik masih menunggu HP Android terhubung (bersama tes APK `P0-05`).

---

## [Unreleased] — Phase 0: Project foundation

### 2026-12-25

#### Added
- Menyusun [docs/task.md](../docs/task.md) berdasarkan baseline dokumentasi (`IMPLEMENTATION.md`, `RULES.md`, `ROADMAP.md`) dan audit kondisi repositori awal.
- Menyiapkan kerangka folder proyek sesuai `docs/STRUCTURE.md` (40 direktori daun dengan `.gitkeep` pada folder kosong):
  - `assets/` (`animations`, `audio`, `fonts`, `materials`, `models`, `textures`)
  - `data/` (`economy`, `hardware`, `jobs`, `localization`, `services`)
  - `scenes/` (`interactables`, `locations`, `player`, `ui`, `world`)
  - `src/` (`core/`, `gameplay/`, `platform/`, `presentation/`, `simulation/`)
  - `tests/` (`gameplay`, `integration`, `unit`)
  - `tools/`
- Memasang `addons/gdUnit4` (`v7.0.0`, commit `0cd4eb79228fb36f61200905fa4c02afc8cfee10`) untuk kompatibilitas Godot `4.8`.
- Menambahkan smoke unit test di `tests/unit/test_smoke.gd`.
- Menambahkan scene uji coba awal `scenes/world/phase0_test_scene.tscn` beserta HUD diagnostik read-only `src/presentation/ui/device_diagnostics_hud.gd` (FPS, rata-rata/puncak frame time, renderer, GPU, OS/model perangkat, ukuran jendela, static memory).
- Menambahkan preset export Android `export_presets.cfg` (`arm64-v8a`, `com.sandbox.itcareersim`, mengecualikan `addons/gdUnit4/*`, `tests/*`, `docs/*`, `reports/*`, `CHANGELOG/*`, `tools/*`, `build/*`).
- Memasang template export Android Godot `4.8.stable` (`412.2 MB`: `android_debug.apk`, `android_release.apk`, `android_source.zip`, `version.txt`) di `%APPDATA%\Godot\export_templates\4.8.stable` (file `.tpz` sementara dihapus setelah ekstraksi).
- Memasang paket Android SDK `build-tools/36.1.0` via `sdkmanager` (dibutuhkan oleh Godot `4.8.stable`).
- Membangun debug APK pertama `build/android/it_career_sim_debug.apk` (`26.3 MB`, `arm64-v8a`, signed & verified).

#### Changed
- `project.godot`:
  - Menetapkan `application/run/main_scene` sementara ke `res://scenes/world/phase0_test_scene.tscn`.
  - Mengaktifkan kompresi tekstur Android `rendering/textures/vram_compression/import_etc2_astc=true` (wajib untuk export Android).
  - Plugin `res://addons/gdUnit4/plugin.cfg` tercatat aktif di `editor_plugins/enabled`.
- `docs/STRUCTURE.md`: disinkronkan dengan struktur repositori aktual (`docs/`, `CHANGELOG/`, `addons/godot_mcp_toolkit/`, `addons/gdUnit4/`, `reports/`, `export_presets.cfg`, `build/`).
- `docs/TAD.md`: menambahkan catatan versi toolchain aktual (`P0-02`) — Godot `4.8.stable.official.6b1d9928d`, `Jolt Physics`, Android SDK/NDK/JDK/ADB, export templates, status APK debug, dan catatan keamanan `MCPRuntimeServer` saat export.
- `docs/QA_TESTING.md`: menambahkan versi `addons/gdUnit4` dan perintah menjalankan unit test headless CLI.

#### Verified
- Versi engine: `Godot 4.8.stable.official.6b1d9928d`.
- Unit smoke test headless (`runtest.cmd --headless -a res://tests/unit -c`): **2/2 lulus** (`38 ms`, `exit code 0`).
- Validasi skrip `device_diagnostics_hud.gd` (`script_check`): valid (`0` diagnostik).
- Uji live editor `phase0_test_scene.tscn`: berjalan normal (`60 FPS` / `16.67 ms`, renderer `mobile`, GPU Intel HD Graphics 620, static mem `135.0 MB`, tanpa warning/error baru).
- Export Android debug APK (`--headless --export-debug "Android"`): **berhasil** (`exit code 0`, `26.3 MB`, aligned, signed dengan `apksigner`, verified).

#### Notes & Pending
- `P0-01` (inisialisasi Git, pembaruan `.gitignore` termasuk `reports/` dan `build/`) masih ditunda sementara sesuai arahan.
- Uji instalasi & performa APK pada **perangkat Android fisik** belum dilakukan (`adb devices -l` masih kosong).
- Renderer final (`mobile` vs `compatibility`) dan orientasi layar final masih `TBD` sampai hasil uji perangkat fisik tersedia.
- JDK saat ini adalah OpenJDK `25.0.4.1+1` (export prebuilt APK + `apksigner` berhasil; jika nanti memakai custom Gradle build, tetap perlu uji kompatibilitas JDK 17 vs 25).
- Addon `addons/godot_mcp_toolkit` (`MCPRuntimeServer`) otomatis menonaktifkan diri di luar editor (`not OS.has_feature("editor")`).
