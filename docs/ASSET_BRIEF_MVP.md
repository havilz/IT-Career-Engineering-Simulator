# MVP Asset Brief — Server Technician

> Dokumen acuan pembuatan aset 3D **tahap awal (MVP)** sebelum modeling di Blender, mengikuti [ASSET_PIPELINE.md](./ASSET_PIPELINE.md) dan [PERFORMANCE.md](./PERFORMANCE.md).
>
> **Target visual:** Stylized 3D low/mid-poly yang bersih, ringan untuk **Android kelas menengah (RAM 6 GB, 30–60 FPS)**.

---

## 1. Standar Global (Wajib Sama untuk Semua Aset)

| Aturan | Nilai |
|---|---|
| Skala | `1 Blender unit = 1 meter` |
| Orientasi depan | Menghadap sumbu **`-Z`** di Godot (`+Y` ke atas) |
| Format export | **`.glb` (glTF 2.0 binary)** di folder `assets/models/` |
| Apply transform | Wajib *Apply Rotation & Scale* sebelum export |
| Shading | Flat/smooth secukupnya; **tanpa shader berat** |
| Texture | Utamakan **warna solid/shared material** dulu; jika pakai tekstur, maksimal `512×512`–`1024×1024` (atlas bila perlu) |
| Kabel | **Tidak perlu dimodel statis di Blender** — sudah dibuat prosedural ringan via `CableVisual` di Godot |
| Collision | Kotak sederhana (`BoxShape3D`) di Godot, tidak memakai mesh detail |

---

## 2. Shared Materials (Dipakai Ulang Agar Ringan)

| Nama Material | Warna Dasar (Hex perkiraan) | Roughness | Dipakai oleh |
|---|---|---|---|
| `MAT_Metal_Dark` | `#232A36` (abu-biru gelap) | `0.55` | Frame rack, casing switch |
| `MAT_Metal_Server` | `#3A4B63` (biru baja) | `0.45` | Chassis server 2U, PSU |
| `MAT_Metal_Light` | `#9CA5B4` (aluminium) | `0.35` | Rel rack, baut, heatsink |
| `MAT_PCB_Green` | `#236B4A` (hijau papan sirkuit) | `0.50` | Motherboard, keping RAM |
| `MAT_Wood_Desk` | `#7A5C3D` (kayu hangat) | `0.75` | Meja kerja (workbench) |
| `MAT_PDU_Accent` | `#52422E` / oranye gelap | `0.55` | Body PDU |
| `MAT_Plastic_Black` | `#1C1F24` (hitam doff) | `0.65` | Konektor, kipas, trim |
| `MAT_Port_Metal` | `#B8C2D1` (perak) | `0.30` | Port LAN RJ45, port power |

> **Catatan LED:** lampu indikator daya & link tetap dikendalikan oleh script Godot (`StandardMaterial3D` emission hijau/biru/merah/gelap), jadi cukup beri objek/titik kecil terpisah atau gunakan posisi node `Marker3D`.
>
> **Catatan tanpa Blender:** aset khusus server/hardware dibuat sebagai **prefab modular low-poly langsung di Godot** (`scenes/interactables/sm_*.tscn`) memakai shared materials di `assets/materials/*.tres`, sedangkan barang umum (meja/kursi) dapat memakai aset 3D gratis (CC0 `.glb`) di `assets/models/`.

---

## 3. Daftar Aset MVP — Prioritas 1 (Rack & Server Room)

Mengganti kotak polos di [phase3_rack_network_scene.tscn](../scenes/world/phase3_rack_network_scene.tscn).

| File / Asset ID | Nama & Fungsi | Ukuran (L × T × D) | Pivot | Titik Sambungan (`Marker3D`) | Target Tris | Material | Status |
|---|---|---|---|---|---|---|---|
| `SM_ServerRack_01.glb` | Rak server 12U terbuka/semi-terbuka | `0.92 × 2.10 × 0.72 m` | Tengah-bawah lantai (`y=0`) | Slot U1–U12, sisi kanan untuk PDU | `600–1.200` | `MAT_Metal_Dark`, `MAT_Metal_Light` | `[x]` Prefab Godot (`sm_server_rack_01.tscn`) |
| `SM_ServerChassis_2U_01.glb` | Unit server 2U (cocok dengan `chassis_2u_basic`) | `0.76 × 0.24 × 0.66 m` | Tengah badan (`y=0` pusat) | `PowerPort`, `LanPort`, `PowerLed`, `NicLed` | `400–900` | `MAT_Metal_Server`, `MAT_Plastic_Black`, `MAT_Port_Metal` | `[x]` Prefab Godot (`sm_server_chassis_2u_01.tscn`) |
| `SM_NetworkSwitch_01.glb` | Switch 8-port 1U (`sw_01`) | `0.76 × 0.11 × 0.45 m` | Tengah badan | `LanPort1`–`4`, `PowerPort`, `PowerLed`, `PortLed` | `300–700` | `MAT_Metal_Dark`, `MAT_Port_Metal`, `MAT_Plastic_Black` | `[x]` Prefab Godot (`sm_network_switch_01.tscn`) |
| `SM_PDU_Strip_01.glb` | Vertical PDU 6 outlet (`pdu_01`) | `0.12 × 1.35 × 0.12 m` | Tengah badan | `Outlet1`–`6`, `PowerLed` | `200–450` | `MAT_PDU_Accent`, `MAT_Plastic_Black` | `[x]` Prefab Godot (`sm_pdu_strip_01.tscn`) |

---

## 4. Daftar Aset MVP — Prioritas 2 (Workbench & Komponen Hardware)

Mendukung [phase1_prototype_scene.tscn](../scenes/world/phase1_prototype_scene.tscn) dan data [components.json](../data/hardware/components.json).

| File / Asset ID | ID Data Terkait | Ukuran (L × T × D) | Pivot | Target Tris | Material | Status |
|---|---|---|---|---|---|---|
| `SM_Workbench_01.glb` | — (meja kerja) | `2.20 × 0.85 × 1.00 m` | Tengah-bawah kaki (`y=0`) | `300–700` | `MAT_Wood_Desk`, `MAT_Metal_Dark` | `[ ]` Belum |
| `SM_Motherboard_01.glb` | `mb_lga1700_ddr4`, `mb_am4_ddr4` | `0.24 × 0.04 × 0.24 m` | Tengah-bawah PCB | `300–600` | `MAT_PCB_Green`, `MAT_Metal_Light`, `MAT_Plastic_Black` | `[ ]` Belum |
| `SM_CPU_01.glb` | `cpu_i5_12400`, `cpu_ryzen5_5600` | `0.04 × 0.01 × 0.04 m` | Tengah-bawah | `40–100` | `MAT_Metal_Light`, `MAT_PCB_Green` | `[ ]` Belum |
| `SM_Cooler_Air_01.glb` | `cooler_air_basic` | `0.12 × 0.14 × 0.08 m` | Tengah-bawah baseplate | `200–500` | `MAT_Metal_Light`, `MAT_Plastic_Black` | `[ ]` Belum |
| `SM_RAM_Stick_01.glb` | `ram_ddr4_16gb`, `ram_ddr5_16gb` | `0.13 × 0.03 × 0.01 m` | Tengah-bawah pin | `60–150` | `MAT_PCB_Green`, `MAT_Metal_Light` | `[ ]` Belum |
| `SM_SSD_NVMe_01.glb` | `ssd_nvme_512gb` | `0.08 × 0.005 × 0.02 m` | Tengah-bawah | `40–100` | `MAT_Plastic_Black`, `MAT_PCB_Green` | `[ ]` Belum |
| `SM_SSD_SATA_01.glb` | `ssd_sata_512gb` | `0.10 × 0.01 × 0.07 m` | Tengah-bawah | `40–120` | `MAT_Metal_Dark`, `MAT_Port_Metal` | `[ ]` Belum |
| `SM_PSU_01.glb` | `psu_100w_weak`, `psu_550w_basic` | `0.15 × 0.09 × 0.14 m` | Tengah-bawah | `150–400` | `MAT_Metal_Server`, `MAT_Plastic_Black` | `[ ]` Belum |

---

## 5. Urutan Pengerjaan yang Disarankan

1. **Batch 1 (paling kelihatan langsung):** `SM_ServerRack_01`, `SM_ServerChassis_2U_01`, `SM_NetworkSwitch_01`, `SM_PDU_Strip_01` → langsung pasang ke [phase3_rack_network_scene.tscn](../scenes/world/phase3_rack_network_scene.tscn).
2. **Batch 2 (meja kerja & barang pegangan):** `SM_Workbench_01`, `SM_PSU_01`, `SM_RAM_Stick_01` → pasang ke [phase1_prototype_scene.tscn](../scenes/world/phase1_prototype_scene.tscn).
3. **Batch 3 (komponen rakitan lengkap):** `SM_Motherboard_01`, `SM_CPU_01`, `SM_Cooler_Air_01`, `SM_SSD_NVMe_01`, `SM_SSD_SATA_01`.

---

## 6. Checklist Quality Control per Aset

- [ ] Nama file sesuai konvensi `SM_<Nama>_01.glb` di `assets/models/`.
- [ ] Ukuran sesuai tabel (`1 unit = 1 meter`) dan *Rotation/Scale* sudah di-apply.
- [ ] Pivot sesuai kebutuhan penempatan (lantai/meja/rack).
- [ ] Jumlah triangle masih di bawah batas target.
- [ ] Hanya memakai shared materials (tidak ada material duplikat kosong).
- [ ] Berhasil di-import ke Godot `4.8` tanpa material hilang atau orientasi terbalik.
