# Implementation Plan

## 1. Tujuan

Mengatur urutan implementasi agar proyek menghasilkan vertical slice yang dapat dimainkan sebelum membangun seluruh simulasi dan dunia.

## 2. Aturan

- Satu fase dipecah menjadi task kecil.
- Jangan memulai fase berikutnya jika exit criteria fase aktif belum terpenuhi.
- Setiap task memiliki requirement, file scope, acceptance criteria, dan test.
- Perbarui dokumen sebelum kode.

## 3. Tahapan

### Phase 0 — Project foundation
- Buat repository dan project Godot.
- Tetapkan versi engine dan export environment.
- Buat struktur minimal.
- Konfigurasikan GdUnit4/test runner.
- Buat scene test dan build Android kosong.

Exit criteria:
- project terbuka tanpa error;
- build Android dapat dipasang dan dijalankan;
- aturan repository tersedia.

### Phase 1 — Player and interaction prototype
- Character controller.
- Hybrid camera prototype.
- Touch input prototype.
- Raycast/interactable contract.
- Interaksi ambil/pasang objek sederhana.

Exit criteria:
- kontrol nyaman pada perangkat fisik;
- interaksi konsisten;
- tidak ada ketergantungan simulasi pada node visual.

### Phase 2 — Hardware assembly vertical slice
- Hardware component definitions.
- Slot/socket model.
- Compatibility validation.
- Inventory/workbench.
- Assemble one basic server.
- Error feedback untuk konfigurasi salah.

Exit criteria:
- satu server dapat dirakit;
- kombinasi valid/invalid diuji;
- state bertahan saat scene berpindah.

### Phase 3 — Rack, power, and network
- Rack placement.
- PDU/power connection.
- Switch and port model.
- Cable connection model.
- Link state and network topology.
- Visual cable representation.

Exit criteria:
- server dapat dipasang dan dihubungkan;
- kabel terputus memengaruhi link state;
- integration tests lulus.

### Phase 4 — Virtual OS and service
- Virtual host boot lifecycle.
- OS install state.
- Basic terminal/parser.
- User/permission abstraction.
- Service manager.
- Satu service contoh dan health check.

Exit criteria:
- command membaca/mengubah state yang tervalidasi;
- service bergantung pada kondisi host/network yang relevan.

### Phase 5 — Job and career loop
- Job templates and generated variations.
- Requirements and validation.
- Reward, reputation, experience.
- Accept/complete job flow.
- Basic marketplace UI.

Exit criteria:
- pemain menerima dan menyelesaikan satu pekerjaan end-to-end;
- reward berdasarkan hasil validasi.

### Phase 6 — Persistence and polish
- Versioned save/load.
- Error recovery.
- UI/UX refinement.
- Audio/feedback.
- Performance optimization and device testing.

Exit criteria:
- sesi dapat disimpan dan dilanjutkan;
- tidak ada kehilangan state penting;
- target perangkat diuji.

## 4. Task template

Setiap task harus mencantumkan:
- ID/judul
- Tujuan
- Requirement dan non-goal
- Dokumen acuan
- File/module scope
- Acceptance criteria
- Unit/integration/manual test
- Risiko dan dependensi

## 5. Work sequence

Untuk setiap task:
1. Baca dokumentasi dan kode terkait.
2. Tulis rencana singkat.
3. Update dokumentasi bila requirement berubah.
4. Implementasikan satu irisan kecil.
5. Jalankan test dan static checks yang tersedia.
6. Review diff.
7. Catat hasil dan pekerjaan lanjutan.
