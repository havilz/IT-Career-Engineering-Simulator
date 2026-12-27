# Asset Pipeline

## 1. Tujuan

Menetapkan alur produksi aset 3D, UI, animasi, dan audio agar konsisten, ringan, dan mudah dipelihara.

## 2. Tools dan format

| Kebutuhan | Tool/format |
|---|---|
| Modeling, UV, material, animation | Blender |
| Runtime interchange | glTF/GLB |
| Engine integration | Godot import pipeline |
| UI | Godot Control nodes |
| Audio | Format yang didukung Godot; pilih kompresi sesuai jenis audio |

## 3. Alur aset 3D

1. Buat asset brief dan ukuran acuan.
2. Model low/mid-poly sesuai jarak kamera.
3. Terapkan naming convention.
4. Buat UV dan material.
5. Buat collision mesh terpisah jika diperlukan.
6. Buat LOD untuk objek yang memerlukannya.
7. Export GLB.
8. Import ke Godot.
9. Periksa skala, orientasi, material, pivot, collision, dan animasi.
10. Uji pada perangkat Android target.

## 4. Naming convention

Gunakan nama deskriptif dan konsisten, misalnya:
- `SM_ServerRack_01`
- `SM_ServerChassis_01`
- `SM_EthernetCable_Cat6_01`
- `MAT_Metal_Dark`
- `TEX_ServerRack_BaseColor`
- `ANIM_ServerDoor_Open`

Prefix adalah konvensi awal dan dapat disesuaikan sekali sebelum produksi aset besar dimulai.

## 5. Modular assets

Utamakan aset modular untuk:
- rack dan rack units;
- server chassis;
- komponen hardware;
- workbench;
- kabel dan konektor;
- ruangan kantor/server room.

Modularitas harus membantu reuse tanpa membuat setiap objek menjadi terlalu banyak draw calls atau node.

## 6. Scale dan pivot

- Tetapkan satuan skala yang konsisten.
- Tentukan pivot berdasarkan kebutuhan placement/interaction.
- Komponen yang dipasang pada slot harus memiliki attachment point yang jelas.
- Ukuran fisik gameplay harus konsisten dengan collision dan socket/slot data.

## 7. Materials dan textures

- Reuse material bila memungkinkan.
- Hindari texture resolusi tinggi tanpa kebutuhan visual.
- Gunakan texture compression yang sesuai target Android.
- Pertimbangkan atlas untuk kelompok aset yang cocok.
- Hindari shader kompleks tanpa alasan dan hasil profiling.

## 8. Cable assets

Kabel dapat dibuat sebagai mesh/curve yang mengikuti titik koneksi. Identitas endpoint dan status koneksi disimpan pada Network Simulation Core. Mesh kabel hanya visualisasi hubungan tersebut.

## 9. Asset metadata

Setiap aset gameplay penting perlu metadata:
- asset ID;
- kategori;
- ukuran/slot;
- collision requirement;
- interaction points;
- LOD profile;
- dependency;
- status produksi/review.

## 10. Quality checklist

- Skala benar.
- Pivot benar.
- Tidak ada geometry/material yang tidak diperlukan.
- Collision sesuai.
- LOD diuji jika tersedia.
- Tidak ada material hilang.
- Import berhasil pada versi Godot yang dipatok.
- Performa diuji pada scene representatif.
