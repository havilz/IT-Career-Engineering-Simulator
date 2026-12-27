# Game Design Document (GDD)

## 1. Identitas game

- **Working title:** IT Career & Engineering Simulator
- **Genre:** Career simulation, engineering simulation, sandbox
- **Platform awal:** Android
- **Mode awal:** Offline single-player
- **Perspektif:** Hybrid FPS/TPS
- **Visual:** Stylized 3D
- **Fokus rilis awal:** Server Technician

## 2. Visi

Membangun game simulasi karier IT yang memberi pemain kebebasan menentukan jalur hidup dan profesinya. Pemain tidak dikunci pada satu kelas atau jalur linear. Keterampilan dapat dipelajari, pekerjaan dapat berganti, dan aktivitas engineering terhubung dalam sebuah ekosistem.

Contoh alur yang diharapkan:

1. Pemain menerima pekerjaan untuk merakit server sesuai spesifikasi klien.
2. Komponen dipilih dan dirakit dengan mempertimbangkan kompatibilitas.
3. Server dipasang pada rack dan dihubungkan ke PDU serta switch.
4. Pemain memasang dan mengonfigurasi sistem operasi virtual.
5. Layanan dijalankan dan diuji.
6. Server dipantau; masalah fisik atau konfigurasi dapat memengaruhi layanan.
7. Pada fase karier berikutnya, pemain dapat membuat aplikasi dan men-deploy aplikasi tersebut ke server yang dikelolanya.

## 3. Pilar desain

### 3.1 Kebebasan karier
Pemain dapat menjadi pegawai, kontraktor, freelancer, atau pemilik perusahaan. Pergantian jalur tidak menghapus keterampilan yang telah diperoleh.

### 3.2 Engineering yang saling terhubung
Hardware, sistem operasi, jaringan, aplikasi, dan monitoring menggunakan state yang konsisten. Tindakan pada satu lapisan dapat berdampak pada lapisan lain.

### 3.3 Belajar melalui pemahaman
Game memberikan dokumentasi, manual, petunjuk, dan pesan error yang membantu pemain memahami penyebab masalah. Tutorial tidak harus memaksa pemain mengikuti satu jalur.

### 3.4 Simulasi yang dapat dipercaya
Konfigurasi dan tindakan harus memiliki konsekuensi yang masuk akal. Game tidak boleh sekadar menampilkan terminal atau dashboard palsu tanpa state yang mendasarinya.

### 3.5 Sandbox yang berkembang
Rilis awal dibatasi agar dapat diselesaikan, tetapi arsitektur dan desain konten tidak menghalangi penambahan profesi dan area.

## 4. Pengalaman awal pemain

Konsep awal:
- Pemain memulai di kamar tidur sederhana.
- Pemain menerima modal awal.
- Komputer pribadi menjadi antarmuka untuk mencari pekerjaan melalui job marketplace.
- Setelah pekerjaan diterima, pemain memperoleh akses ke lokasi kerja seperti kantor atau server room.
- Detail tutorial, durasi onboarding, nilai modal, dan urutan misi masih `TBD`.

## 5. Loop gameplay utama

1. **Discover:** mencari pekerjaan, kontrak, atau peluang.
2. **Plan:** membaca kebutuhan klien, spesifikasi, anggaran, dan batas waktu.
3. **Acquire:** membeli atau mengambil komponen dan tools.
4. **Execute:** melakukan pekerjaan fisik dan konfigurasi teknis.
5. **Validate:** menguji hasil dan memeriksa persyaratan.
6. **Deliver:** menyerahkan pekerjaan dan menerima pembayaran/reputasi.
7. **Progress:** meningkatkan skill, membeli aset, dan membuka peluang baru.

## 6. Rilis awal: Server Technician

### 6.1 Ruang lingkup inti
- Interaksi orang pertama/ketiga dengan objek.
- Workbench dan inventory tools.
- Perakitan PC/server.
- Rack mounting.
- Power dan network cabling.
- BIOS/UEFI virtual.
- Instalasi sistem operasi virtual.
- Konfigurasi dasar jaringan.
- Pengelolaan service dasar.
- Troubleshooting dan validasi pekerjaan.
- Job marketplace dan sistem kontrak dasar.

### 6.2 Tools
Contoh tools yang direncanakan:
- Obeng
- Thermal paste
- Tang
- Cable ties
- Anti-static wrist strap
- LAN crimper
- LAN cable tester
- Multimeter

Setiap tool yang masuk rilis harus mempunyai fungsi gameplay yang nyata. Tool dekoratif harus diberi label sebagai kosmetik dan tidak boleh disalahartikan sebagai alat simulasi.

### 6.3 Komponen hardware
Contoh komponen:
- Case dan rack server
- Motherboard
- CPU dan CPU cooler
- RAM dengan kapasitas dan tipe berbeda
- NVMe SSD, SATA SSD, HDD
- GPU/VGA jika relevan
- Fan
- PSU
- Kabel power, LAN, konektor, dan PDU
- Switch

Setiap komponen memiliki atribut dan aturan kompatibilitas yang didefinisikan dalam data, bukan hardcoded pada satu misi.

### 6.4 Contoh misi
- Merakit server berdasarkan spesifikasi klien.
- Mengganti RAM yang rusak.
- Migrasi HDD ke SSD.
- Mendiagnosis server gagal boot.
- Memperbaiki koneksi LAN.
- Memasang server pada rack.
- Mengatur alamat IP.
- Menginstal Linux server virtual.
- Mengaktifkan SSH dan firewall.
- Memasang monitoring dasar.

## 7. Sistem karier dan ekonomi

Sistem yang direncanakan:
- Job marketplace dengan posting yang bervariasi.
- Persyaratan skill, pengalaman, tingkat kesulitan, anggaran, dan imbalan.
- Gaji, kontrak, reputasi, pengalaman, dan promosi.
- Resign dan berpindah pekerjaan.
- Freelance sejak awal atau setelah bekerja.
- Membeli tools, perangkat, kendaraan, rumah, kantor, dan gudang.
- Biaya operasional seperti sewa, listrik, internet, dan pengadaan.
- Merekrut NPC untuk membantu perusahaan.

Semua angka ekonomi harus berasal dari konfigurasi/data balance, bukan tersebar di script gameplay.

## 8. Jalur profesi jangka panjang

Urutan bukan janji rilis dan bukan jalur wajib:
- Server Technician / Server Engineer
- Network Engineer
- Software Engineer
- DevOps Engineer
- Cloud Engineer
- Cybersecurity Engineer
- Database Administrator
- Profesi terkait lainnya

Pemain dapat mengembangkan beberapa kompetensi. Sistem skill harus mendukung spesialisasi tanpa mengunci pemain secara permanen.

## 9. Sistem software builder masa depan

Konsep awal untuk jalur Software Engineer adalah visual app builder berbasis node:
- Node UI: Button, Text Input, Image, Form, Navigation, List View.
- Node event: On Click dan event lain.
- Node logic: validasi, kondisi, branch, transformasi data.
- Node data: model, database, query.
- Node API: request dan integrasi.
- Koneksi antar-node membentuk alur aplikasi.
- Aplikasi dapat di-preview, diuji, di-debug, dan dipublikasikan dalam simulasi game.

Warna node yang diusulkan:
- Kuning: UI/component
- Biru: logic
- Hijau: data/database
- Ungu: API/integration
- Oranye: event

Ini adalah arah desain, bukan spesifikasi final. Evaluasi UX layar sentuh dan kompleksitas runtime harus dilakukan sebelum implementasi.

## 10. Dunia game

Ekspansi area jangka panjang:
- Area perumahan
- Distrik perkantoran
- Data center
- Kawasan industri
- Toko komputer
- Kampus
- Kawasan bisnis

Rilis awal harus menggunakan area terbatas yang mendukung loop gameplay inti.

## 11. Batasan rilis awal

Tidak termasuk sampai disetujui sebagai scope:
- Multiplayer online.
- Kota open-world berskala besar.
- Seluruh profesi IT.
- Simulasi jaringan/OS dengan cakupan setara sistem produksi nyata.
- Ekonomi perusahaan kompleks dan perekrutan besar-besaran.
- App builder lengkap.

## 12. Kriteria keberhasilan vertical slice

Pemain dapat menerima satu pekerjaan, merakit satu server sederhana, memasangnya pada rack, menghubungkan power dan LAN, memasang OS virtual, mengaktifkan satu service, memvalidasi hasil, lalu menyelesaikan pekerjaan. Kesalahan pada hardware atau jaringan harus dapat menyebabkan hasil validasi gagal dengan alasan yang dapat dipahami.
