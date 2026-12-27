# Performance & Device Specification

## 1. Target

| Parameter | Target |
|---|---|
| Platform | Android |
| Kelas perangkat | Mid-range |
| Baseline RAM perangkat | 6 GB |
| Frame rate | Adaptive 30–60 FPS |
| 60 FPS frame budget | ~16.67 ms |
| 30 FPS frame budget | ~33.33 ms |
| Visual | Stylized 3D |
| Mode awal | Offline single-player |

Target ini adalah sasaran desain, bukan jaminan kompatibilitas seluruh perangkat 6 GB.

## 2. Renderer

Belum final. Buat prototype kecil dengan Compatibility dan Mobile renderer. Uji pada beberapa perangkat yang mewakili GPU dan versi Android berbeda. Jangan memilih hanya berdasarkan RAM perangkat.

## 3. Visual strategy

- Gunakan baked lighting untuk area yang relatif statis bila sesuai.
- Batasi realtime shadows dan jumlah shadow-casting lights.
- Batasi post-processing.
- Gunakan material sederhana dan shared materials.
- Terapkan LOD pada objek yang relevan.
- Gunakan occlusion culling bila scene mendukung.
- Gunakan instancing untuk objek berulang.
- Sediakan collision mesh sederhana.
- Terapkan texture size dan compression berdasarkan kebutuhan visual.
- Hindari physics simulation untuk setiap kabel; visual kabel dapat memakai curve/mesh, sedangkan konektivitas disimulasikan secara terpisah.

## 4. Memory strategy

Angka working-set harus ditentukan lewat profiling. Perkiraan awal 1.2–1.5 GB dapat digunakan sebagai hipotesis perencanaan, bukan batas resmi atau hasil pengukuran.

- Load aset berdasarkan scene aktif.
- Unload resource yang tidak lagi dibutuhkan.
- Hindari menyimpan referensi node/texture besar tanpa alasan.
- Gunakan texture import settings yang konsisten.
- Periksa memory growth selama sesi 30–60 menit.
- Uji perangkat dengan RAM lebih rendah untuk mengetahui perilaku degradasi.

## 5. Adaptive quality

Sistem kualitas dapat menurunkan:
- shadow quality/distance;
- efek visual;
- resolusi render atau scale;
- detail LOD;
- target frame rate dari 60 ke 30.

Gunakan ambang waktu dan hysteresis agar kualitas tidak naik-turun terlalu sering. Thermal state dan sustained performance lebih penting daripada spike satu frame.

## 6. Simulation performance

- Pisahkan simulation tick dari render FPS.
- Hindari full-world polling setiap frame.
- Utamakan event-driven updates.
- Batasi jumlah entity aktif sesuai kebutuhan scene.
- Profiling harus memisahkan CPU, GPU, physics, script, dan memory.

## 7. Benchmark scenes

1. Bedroom: movement, camera, interaction.
2. Workbench: banyak objek kecil dan inventory.
3. Server Room: rack, server, cable visuals, lights.
4. Virtual Computer: desktop UI, terminal, dashboard/SubViewport.

## 8. Test protocol

- Uji perangkat fisik, bukan hanya editor.
- Catat model perangkat, chipset/GPU, versi Android, renderer, build, dan pengaturan.
- Ukur frame time dan kestabilan, bukan FPS rata-rata saja.
- Jalankan sesi 30–60 menit untuk thermal throttling dan memory growth.
- Uji transisi antar-scene dan resume dari background.
- Tetapkan minimum device profile setelah data uji tersedia.

## 9. Tooling

- Godot Profiler dan Rendering Profiler.
- Android profiling tools.
- Android GPU Inspector jika didukung perangkat.
- GdUnit4 untuk pengujian logika.
- Physical-device build untuk validasi akhir.
