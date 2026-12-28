# Karakter Pria (asset game 3D)

Karakter pria dengan rig Mixamo (`mixamorig`) untuk kamera isometrik: idle, jalan, lari, dan duduk. Badan dari "Male Base Model" dengan rig Mixamo (`mixamorig`). Kursi, pakaian, dan rambut **belum** ada di asset ini.

## Cari cepat

| Mau apa | Lihat |
|---|---|
| Model, rig, dan animasi | `male.glb` |
| Kontrol dan kondisi (game) | `character_controller.gd` (turunan `PlayerController`) |
| Gerak dasar, lompat, interaksi | `src/presentation/camera/player_controller.gd` |
| Kecepatan, jarak duduk, kamera | variabel `@export` di `character_controller.gd` |
| Susunan node | `scenes/characters/player.tscn` |

## Ukuran

Tinggi sekitar 1,81 m. Satuan meter, titik asal di lantai, depan menghadap +Z. 1 material bertekstur.

## Isi GLB

| Node | Isi |
|---|---|
| `Armature` | rangka, berskala 0,01 |
| `Male_Body` | badan |
| `mixamorig:*` | tulang, misalnya `mixamorig:Hips`, `mixamorig:RightHand` |

Godot biasanya mengganti `:` pada nama tulang menjadi `_` saat import.

Tulang jari tetap ada, tetapi badan tidak mengikutinya. Jari ikut telapak tangan.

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
| Jalan | WASD / panah | `walk` | 1,5 m/s |
| Lari | Shift + gerak | `run` | 4 m/s |
| Di udara | Space | animasi terakhir, diperlambat | lompat 4,5 m/s |
| Duduk di lantai | C | `sit_floor` | 0 |
| Duduk di kursi | E (tidak ada objek interaksi di depan) | `sit_chair` | 0 |
| Interaksi | E (ada objek di depan) | tidak berubah | - |
| Taruh barang | G | tidak berubah | - |

Mekanisme:
- Saat duduk, tekan C, E, W, A, S, D, atau Space untuk berdiri. Ada jeda 0,6 detik sebelum bisa bergerak.
- Duduk hanya bisa dimulai saat karakter menapak lantai.
- Controller **tidak mendeteksi kursi**. Berdiri membelakangi objek, lalu tekan E. Model mundur sejauh `mundur_duduk` (0,5 m), collision tetap di tempat.
- Tinggi dudukan yang pas sekitar 0,44 m.
- Kamera isometrik tetap (ortografik). Mouse tidak memutar kamera, dan ganti mode FPP/TPP dimatikan.

## Pemakaian

Susunan node di `player.tscn`:

```text
Player (CharacterBody3D)          <- character_controller.gd
├── Model (Node3D)
│   ├── MaleCharacter             <- instance male.glb
│   └── HoldAnchor                <- posisi barang yang dipegang
├── PlayerCollision               <- kapsul: radius 0,32, tinggi 1,8, posisi Y 0,9
└── CameraPivot
    └── SpringArm3D
        └── Camera3D
            └── InteractRay
```

Nama `Model`, `CameraPivot`, `SpringArm3D`, `Camera3D`, `InteractRay`, dan `HoldAnchor` harus sama persis. Nama instance GLB bebas.

`player.tscn` meng-instance `male.glb` sebagai `MaleCharacter`. Controller karakter yang sudah ada tetap dipakai tanpa perubahan.
## Status verifikasi

- `male.glb` dengan `player.tscn` sudah diuji di Godot 4.8 tanpa tampilan: `idle`, duduk di lantai, duduk di kursi, berdiri.
- Animasi `idle`, `walk`, `run`, `sit_floor`, `sit_chair`, `agree` dicek lewat render. `headShake`, `sad_pose`, `sneak_pose` belum dicek pada model ini.
- Jalan, lari, lompat, dan interaksi belum diuji dengan input di game.
- Pose `sit_floor` dan `sit_chair` dibuat lewat script (bukan motion capture).
- **Belum ada animasi transisi duduk dan berdiri**, hanya perpaduan antar-pose.
- Kulit dipasang otomatis. Cek lipatan bahu, pinggul, dan lutut dari dekat.
- Lisensi dan asal rig serta animasi belum dipastikan. Cek sebelum game dirilis.

## Kredit dan lisensi

Wajib dicantumkan di game:

"Male Base Model" oleh gome70, https://sketchfab.com/3d-models/male-base-model-c613f570ecda43628018e78ef932b89d
Lisensi CC BY 4.0, http://creativecommons.org/licenses/by/4.0/
Diubah: pose diluruskan, diberi rangka dan animasi.

## Referensi

- [Mixamo](https://www.mixamo.com/)
