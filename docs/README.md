# IT Career & Engineering Simulator

> Working title. Nama final game belum ditetapkan.

## Ringkasan

Game simulasi karier dan engineering berbasis 3D dengan fokus awal pada pekerjaan **Server Technician**. Pemain membangun karier secara terbuka: bekerja untuk perusahaan, mengambil kontrak, menjadi freelancer, atau mendirikan perusahaan sendiri. Aktivitas teknis dirancang sebagai sistem yang saling terhubung, bukan kumpulan mini-game terpisah.

## Baseline proyek

| Area | Keputusan saat ini |
|---|---|
| Platform rilis awal | Android |
| Engine | Godot 4.x |
| Bahasa utama | GDScript |
| Perspektif | Hybrid FPS/TPS |
| Visual | Stylized 3D |
| Konektivitas awal | Offline single-player |
| Multiplayer | Rencana fase lanjutan |
| Target perangkat | Android kelas menengah, baseline RAM 6 GB |
| Target frame rate | Adaptive 30–60 FPS |
| Fokus rilis awal | Server Technician |
| Renderer | Belum final; Compatibility dan Mobile perlu diuji pada perangkat target |
| Orientasi layar | Belum final |

Keputusan di atas adalah baseline perencanaan. Perubahan harus dicatat di `TAD.md` dan alasan perubahannya didokumentasikan.

## Dokumen proyek

- `GDD.md` — visi, gameplay, dunia, karier, progresi, dan fitur.
- `TAD.md` — technology stack, arsitektur aplikasi, dan keputusan teknis.
- `SIMULATION_ARCHITECTURE.md` — model simulasi perangkat, sistem operasi virtual, jaringan, dan layanan.
- `PERFORMANCE.md` — target performa, batasan, dan strategi optimasi.
- `ASSET_PIPELINE.md` — standar dan alur produksi aset.
- `STRUCTURE.md` — struktur repository dan batas tanggung jawab modul.
- `RULES.md` — aturan pengembangan yang wajib dipatuhi.
- `IMPLEMENTATION.md` — urutan implementasi dan definition of done.
- `ROADMAP.md` — fase dan prioritas pengembangan.
- `QA_TESTING.md` — strategi pengujian.

## Prinsip pengembangan

1. Dokumentasi diperbarui sebelum implementasi yang mengubah perilaku atau arsitektur.
2. Simulation Core menjadi sumber kebenaran; visual 3D hanya merepresentasikan state simulasi.
3. Sistem dibuat modular dan memiliki batas tanggung jawab yang jelas.
4. Fitur harus memiliki hubungan sebab-akibat yang dapat diuji.
5. Prioritaskan vertical slice yang dapat dimainkan sebelum memperluas konten.
6. Jangan mengunci keputusan teknis yang belum divalidasi pada perangkat nyata.

## Status

Dokumen ini merupakan baseline awal. Detail yang belum diputuskan ditandai `TBD` dan harus diselesaikan sebelum fase implementasi terkait dimulai.
