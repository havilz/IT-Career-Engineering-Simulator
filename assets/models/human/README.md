# Karakter Pria X Bot (asset game 3D)

Karakter humanoid ber-rig Mixamo untuk third-person, dengan idle, jalan, lari, dan idle duduk. Format GLB, controller untuk Godot 4. Kursi dan objek lain **bukan** bagian dari asset ini.

## Cari cepat

| Mau apa | Lihat |
|---|---|
| Model, rig, dan animasi | `Xbot-pria.glb` |
| Kontrol dan kondisi (game) | `character_controller.gd` |
| Kecepatan, lompat, jarak duduk | variabel `@export` di `character_controller.gd` |
| Panel uji (preview) | `coba-model.html` |

Menjalankan preview: buka `coba-model.html` di browser (perlu internet), lalu pilih `Xbot-pria.glb`.

## Ukuran

Tinggi sekitar 1,81 m. Satuan meter, titik asal di antara kaki (lantai), depan menghadap +Z. 67 tulang, sekitar 53 ribu segitiga, 2 material tanpa tekstur.

## Isi GLB

| Node | Isi |
|---|---|
| `Armature` | rangka, berskala 0,01 |
| `Beta_Surface` | badan |
| `Beta_Joints` | sendi |
| `mixamorig:*` | tulang, misalnya `mixamorig:Hips`, `mixamorig:RightHand` |

Godot biasanya mengganti `:` pada nama tulang menjadi `_` saat import.

## Animasi

| Nama | Durasi | Dipakai controller | Isi |
|---|---|---|---|
| `idle` | 2,5 s | ya | berdiri diam |
| `walk` | 0,97 s | ya | jalan di tempat |
| `run` | 0,7 s | ya | lari di tempat |
| `sit_floor` | 2,5 s | ya | duduk bersila |
| `sit_chair` | 2,5 s | ya | duduk di kursi |
| `agree` | 1,83 s | tidak | gestur setuju |
| `headShake` | 2,57 s | tidak | gestur menggeleng |
| `sad_pose` | pose | tidak | pose sedih |
| `sneak_pose` | pose | tidak | pose mengendap |

## Kondisi

| Karakter | Tombol | Animasi | Kecepatan |
|---|---|---|---|
| Diam | tidak ada | `idle` | 0 |
| Jalan | WASD | `walk` | 1,5 m/s |
| Lari | Shift + WASD | `run` | 4 m/s |
| Di udara | Space | animasi terakhir, diperlambat | lompat 4,5 m/s |
| Duduk di lantai | C | `sit_floor` | 0 |
| Duduk di kursi | E | `sit_chair` | 0 |

Mekanisme:
- Saat duduk, tekan C, E, WASD, atau Space untuk berdiri. Ada jeda 0,6 detik sebelum bisa bergerak.
- Duduk hanya bisa dimulai saat karakter menapak lantai.
- Controller **tidak mendeteksi kursi**. Berdiri membelakangi objek, lalu tekan E. Model mundur sejauh `mundur_duduk` (0,5 m), collision tetap di tempat.
- Tinggi dudukan yang pas sekitar 0,44 m.

## Pemakaian

Susunan node yang dibutuhkan script:

```text
Player (CharacterBody3D)        <- character_controller.gd
├── Model                       <- instance Xbot-pria.glb
├── CollisionShape3D            <- kapsul: radius 0,3, tinggi 1,8, posisi Y 0,9
└── Camera3D
```

Taruh `Xbot-pria.glb` dan `character_controller.gd` di `res://`. Nama node harus sama persis.

## Status verifikasi

- Pose `sit_floor` dan `sit_chair` dibuat lewat script (bukan motion capture) dan sudah dicek lewat render.
- **Belum ada animasi transisi duduk dan berdiri**, hanya perpaduan antar-pose.
- Script Godot belum diuji di Godot.
- `coba-model.html` baru dicek sintaksnya, belum dijalankan di browser.
- Lisensi dan asal file model belum dipastikan. Cek sebelum game dirilis.

## Referensi

- [Mixamo](https://www.mixamo.com/)