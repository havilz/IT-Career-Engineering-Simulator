# Development Rules

Aturan ini wajib diikuti oleh developer maupun AI coding agent.

## 1. Documentation first

1. Jangan menulis kode untuk fitur baru sebelum dokumen fitur/arsitektur terkait diperbarui.
2. Jika requirement ambigu, ajukan satu pertanyaan paling penting sebelum implementasi.
3. Perubahan perilaku harus memperbarui dokumentasi dan test.
4. Jangan mengubah keputusan yang berstatus accepted tanpa mencatat alasan dan dampaknya di `TAD.md` atau ADR.

## 2. Architecture

- Simulation Core adalah sumber kebenaran state teknis.
- Presentation tidak boleh menyimpan atau menghitung ulang aturan domain.
- Domain dan Simulation Core tidak boleh bergantung pada scene/UI.
- Gunakan command/use case untuk perubahan state.
- Hindari circular dependency.
- Hindari global mutable state dan singleton yang tidak terkontrol.
- Jangan membuat abstraction berlebihan sebelum ada kebutuhan yang jelas.

## 3. Code quality

- Satu modul/class memiliki tanggung jawab yang jelas.
- Hindari duplikasi logic.
- Gunakan nama yang menjelaskan maksud.
- Fungsi harus memiliki scope kecil dan efek samping terkontrol.
- Validasi input pada boundary sistem.
- Tangani error secara eksplisit; jangan menelan error diam-diam.
- Jangan menambahkan dependency tanpa alasan dan evaluasi ukuran/maintenance.

## 4. Simulation integrity

- Semua perubahan simulasi harus melalui validasi.
- Visual state harus berasal dari simulation state.
- Error harus memiliki kode/kategori dan pesan yang dapat dipahami.
- Jangan membuat terminal/dashboard palsu yang tidak membaca state.
- Setiap dependency antar-sistem harus didokumentasikan dan diuji.
- Abstraksi harus konsisten walaupun tidak meniru seluruh kompleksitas sistem nyata.

## 5. Data and save

- Data konten dipisahkan dari logic.
- Gunakan stable ID.
- Save schema harus memiliki version.
- Perubahan schema memerlukan migration atau strategi kompatibilitas yang jelas.
- Jangan menyimpan referensi node runtime sebagai identitas permanen.

## 6. Testing

- Tambahkan unit test untuk aturan domain.
- Tambahkan integration test untuk interaksi antar-sistem.
- Tambahkan regression test untuk bug yang diperbaiki.
- Jangan menghapus atau melemahkan test hanya agar pipeline lulus.
- Uji build pada perangkat Android fisik untuk fitur yang menyentuh performa/platform.

## 7. AI agent workflow

AI agent wajib:
1. Membaca `README.md`, `RULES.md`, dan dokumen terkait.
2. Menjelaskan rencana file yang akan dibuat/diubah.
3. Tidak mengubah scope tanpa persetujuan.
4. Tidak mengarang API, node, properti, atau perilaku engine.
5. Menjalankan test/lint yang relevan.
6. Melaporkan file yang berubah, test yang dijalankan, hasil, dan keterbatasan.
7. Tidak menyatakan pekerjaan selesai jika test/build belum dijalankan atau gagal.

## 8. Git workflow

- `main`: baseline stabil/release.
- `dev`: integrasi fitur yang sedang dikembangkan.
- Feature branch: satu tujuan perubahan yang terukur.
- Alur: feature branch → review/test → merge ke `dev` → validasi → merge/release ke `main`.
- Jangan commit secret, credential, signing key, atau data pribadi.
- Gunakan commit message yang menjelaskan perubahan.

## 9. Definition of done

Sebuah task selesai bila:
- requirement terpenuhi;
- dokumentasi diperbarui;
- test relevan lulus;
- tidak ada error/regression yang diketahui tanpa dicatat;
- perubahan dapat direview;
- hasil dan batasan dilaporkan.
