# Technical Architecture & Decisions (TAD)

## 1. Tujuan

Dokumen ini mencatat stack, batas arsitektur, dan keputusan teknis. Perubahan arsitektur harus disertai alasan, dampak, dan rencana migrasi bila diperlukan.

## 2. Technology stack

| Area | Pilihan baseline | Status |
|---|---|---|
| Game engine | Godot 4.x stable | Dipilih |
| Bahasa utama | GDScript | Dipilih |
| Native extension | C++ via GDExtension bila terbukti perlu | Opsional |
| 3D authoring | Blender | Dipilih |
| Asset interchange | glTF/GLB | Dipilih |
| UI | Godot Control nodes | Dipilih |
| Character | CharacterBody3D | Baseline |
| Interaction | RayCast3D / query interaksi terpusat | Baseline |
| Camera | Camera3D + SpringArm3D | Baseline |
| Animation | AnimationPlayer / AnimationTree | Baseline |
| Local persistence | Versioned JSON + Godot Resources | Baseline |
| Database lokal | SQLite hanya jika kebutuhan query membenarkan | Evaluasi |
| Testing | GdUnit4 + test harness internal | Direncanakan |
| Version control | Git + GitHub | Dipilih |
| Large assets | Git LFS bila diperlukan | Opsional |
| Backend awal | Tidak diperlukan | Diputuskan |
| Backend masa depan | Go REST/JSON + PostgreSQL | Kandidat |
| Multiplayer masa depan | Godot Multiplayer API + ENet; server-authoritative | Kandidat |

Versi minor/patch Godot, Android SDK, JDK, dan export template harus dipatok dalam catatan build ketika proyek mulai dibuat.

### Catatan Build & Toolchain Aktual (`P0-02`)

Diverifikasi pada `2026-12-25` (mesin dev Windows 10 x64):

| Komponen | Versi / Status | Catatan |
|---|---|---|
| Godot Engine | `4.8.stable.official.6b1d9928d` | Dipatok sebagai versi editor aktif (`project.godot` features: `4.8`, `Mobile`) |
| Physics Engine 3D | `Jolt Physics` | Diatur di `project.godot` |
| Renderer sementara | `mobile` (`d3d12` di Windows) | **Belum final** — tetap wajib diuji vs `compatibility` di perangkat fisik |
| Orientasi layar | `TBD` | Belum dikunci di `project.godot` |
| Android SDK | `C:\android` | `build-tools 36.0.0 & 36.1.0`, `platforms android-35 & android-36`, `ndk 28.2.13676358`, `cmake 3.22.1`, `cmdline-tools latest & latest-2` (`36.1.0` wajib untuk Godot 4.8) |
| ADB (`platform-tools`) | `1.0.41` / `37.0.1-15733141` | Tidak ada perangkat Android fisik terhubung saat audit |
| JDK (`JAVA_HOME`) | `Eclipse Adoptium OpenJDK 25.0.4.1+1 LTS` (`jdk-25.0.4.101-hotspot`) | Export APK prebuilt + `apksigner` **berhasil** (hanya warning restricted method Java); jika nanti memakai custom Gradle build, tetap uji kompatibilitas JDK 17 vs 25 |
| Android Debug Keystore | Tersedia di luar repo (`%APPDATA%\Godot\keystores\debug.keystore`) | Jangan pernah di-commit ke repository |
| Export Templates (`4.8.stable`) | **Terpasang (khusus Android)** | `android_debug.apk`, `android_release.apk`, `android_source.zip`, `version.txt` (`412.2 MB`) di `%APPDATA%\Godot\export_templates\4.8.stable` |
| Texture Compression Android | `ETC2/ASTC` aktif | `rendering/textures/vram_compression/import_etc2_astc=true` di `project.godot` (wajib untuk export Android) |
| Debug APK Uji Coba | **Berhasil dibangun** | `build/android/it_career_sim_debug.apk` (`26.3 MB`, `arm64-v8a`, signed & verified); belum diuji pada perangkat Android fisik |
| Addon dev | `addons/godot_mcp_toolkit` (autoload `MCPRuntimeServer`) | Skrip `mcp_runtime_server.gd` otomatis menonaktifkan diri di luar editor (`not OS.has_feature("editor")`); tetap evaluasi eksklusi file saat release export |
| Test Runner | `addons/gdUnit4` (`v7.0.0`, commit `0cd4eb79228fb36f61200905fa4c02afc8cfee10`) | Dipasang untuk kompatibilitas Godot 4.8 (rilis stabil `v6.2.3` hanya sampai 4.7.1) |

## 3. Arsitektur tingkat tinggi

Lapisan utama:

1. **Presentation Layer**
   - 3D world, UI, camera, animation, audio, interaction feedback.
   - Tidak menjadi sumber kebenaran state hardware atau service.

2. **Gameplay/Application Layer**
   - Use case seperti menerima job, memasang komponen, menghubungkan kabel, menjalankan instalasi, dan menyelesaikan pekerjaan.
   - Mengorkestrasi domain dan mengirim hasil ke presentation.

3. **Simulation Core**
   - Model hardware, compatibility, power, network, virtual OS, service, dan monitoring.
   - Menentukan state dan sebab-akibat.

4. **Domain/Data Layer**
   - Definisi komponen, spesifikasi job, skill, ekonomi, konfigurasi, dan save schema.
   - Data konten dipisahkan dari aturan inti.

5. **Infrastructure Layer**
   - Save/load, asset loading, logging, platform integration, dan adapter engine.

## 4. Prinsip dependency

- Presentation boleh memanggil Application use case.
- Application boleh menggunakan domain dan Simulation Core.
- Domain/Simulation Core tidak boleh bergantung pada scene 3D atau node UI.
- Infrastructure mengimplementasikan port/interface yang dibutuhkan lapisan inti.
- Hindari singleton global yang menyimpan seluruh state game.
- Gunakan dependency injection sederhana melalui composition root atau service registry yang terkontrol.

## 5. Scene dan world

- Lokasi seperti bedroom, office, workshop, dan server room dipisahkan menjadi scene.
- World/Scene Manager bertanggung jawab atas transisi dan lifecycle scene.
- State persisten disimpan di domain/session state, bukan bergantung pada node yang sedang aktif.
- Scene nonaktif tidak perlu tetap berada di memori kecuali ada kebutuhan terukur.
- Virtual computer dapat memakai SubViewport jika hasil profiling dan UX mendukung.

## 6. Interaksi objek

- Gunakan satu jalur interaksi yang konsisten.
- Interactable mengiklankan aksi yang tersedia dan validasi konteks.
- Input player tidak boleh langsung mengubah properti internal komponen secara sembarang.
- Aksi dikirim sebagai command/use case; hasilnya memperbarui simulation state.
- Visual feedback membaca hasil state, bukan menghitung ulang aturan bisnis.

## 7. Simulation tick

- Simulasi tidak boleh bergantung pada jumlah frame render.
- Gunakan tick tetap atau scheduler simulasi yang terkontrol.
- Rendering dapat berjalan adaptif 30–60 FPS sementara simulasi berjalan dengan interval logis tersendiri.
- Hindari proses berat setiap frame; gunakan event-driven updates bila memungkinkan.

## 8. Data dan persistence

- Data katalog hardware, job templates, service definitions, dan balancing dipisahkan dari kode.
- Save file memiliki `schema_version`.
- Load harus memvalidasi versi dan menangani data rusak dengan aman.
- Migrasi save dilakukan secara eksplisit.
- Jangan menyimpan NodePath atau referensi node runtime sebagai identitas permanen objek domain.

## 9. Renderer decision

Renderer final **belum dikunci**. Uji Compatibility dan Mobile pada perangkat Android target yang representatif. Bandingkan:
- kestabilan frame time;
- dukungan fitur visual yang benar-benar digunakan;
- konsumsi memori;
- performa GPU dan CPU;
- kompatibilitas perangkat.

Pilih berdasarkan hasil prototype dan catat perangkat serta build yang diuji.

## 10. Multiplayer masa depan

Belum termasuk rilis awal. Bila dikerjakan:
- server authoritative;
- client mengirim intent/command, bukan menetapkan state final;
- validasi gameplay dan simulasi dilakukan server;
- protokol dan state replication dirancang sebelum implementasi fitur online;
- jangan menganggap save lokal saat ini otomatis aman untuk multiplayer.

## 11. Architecture Decision Records

Setiap keputusan besar dicatat dengan format:
- ID dan tanggal
- Konteks
- Opsi yang dipertimbangkan
- Keputusan
- Alasan
- Konsekuensi positif/negatif
- Status: proposed / accepted / superseded

Keputusan awal penting: Android, Godot, GDScript, stylized 3D, offline single-player, fokus Server Technician.
