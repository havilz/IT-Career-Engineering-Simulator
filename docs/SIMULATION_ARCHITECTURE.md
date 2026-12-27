# Simulation Architecture

## 1. Tujuan

Mendefinisikan simulasi teknis yang memiliki state, aturan, dan hubungan sebab-akibat. Model simulasi adalah sumber kebenaran; model 3D dan UI hanya memvisualisasikan state tersebut.

## 2. Prinsip inti

- Setiap entitas simulasi memiliki identitas stabil.
- Perubahan state terjadi melalui command/use case tervalidasi.
- Sistem menerbitkan event ketika perubahan relevan terjadi.
- Sistem lain bereaksi terhadap event atau membaca state melalui query.
- Aturan domain tidak ditempatkan di script animasi, UI, atau node visual.
- Simulasi harus deterministik sejauh memungkinkan agar mudah diuji dan direproduksi.

## 3. Domain utama

### 3.1 Hardware
Entitas potensial:
- Chassis, motherboard, CPU, RAM module, storage device, GPU, PSU, cooler, fan.
- Rack, rack unit, PDU, switch, cable, connector, port.

Atribut contoh:
- ID/model, kategori, ukuran, tipe, kapasitas, kebutuhan daya, interface, kompatibilitas, kondisi, status pemasangan.

Validasi contoh:
- CPU socket harus cocok dengan motherboard.
- RAM harus cocok dengan generasi/slot yang didukung.
- Modul RAM harus terpasang dengan benar.
- Cooler dan thermal interface harus tersedia untuk kondisi boot yang valid.
- PSU harus memenuhi kebutuhan daya sesuai model perhitungan game.
- Komponen harus berada pada slot/posisi yang sesuai.

### 3.2 Power
Power model memeriksa:
- sumber daya;
- kabel dan koneksi;
- kapasitas PSU/PDU;
- status power switch;
- kebutuhan daya perangkat.

Rilis awal dapat memakai model abstraksi yang sederhana tetapi konsisten. Jangan mengklaim simulasi listrik tingkat engineering jika modelnya hanya pemeriksaan boolean.

### 3.3 Network
Model jaringan terdiri dari:
- node perangkat;
- interface;
- port;
- cable/link;
- switch;
- konfigurasi IP;
- routing/firewall pada fase terkait.

Contoh hubungan sebab-akibat:
1. Kabel LAN dicabut.
2. Link interface berubah menjadi down.
3. Konektivitas host berubah.
4. Service yang membutuhkan jaringan dapat kehilangan dependency.
5. Monitoring menampilkan interface down.
6. Job validation dapat gagal.

Koneksi visual kabel harus merepresentasikan link pada Network Simulation Core. Posisi kabel tidak boleh menjadi satu-satunya sumber kebenaran konektivitas.

### 3.4 Virtual Operating System
OS dalam game adalah simulasi, bukan Linux asli yang berjalan di setiap mesin virtual.

Komponen konseptual:
- virtual filesystem;
- user dan permission;
- process model;
- command parser;
- service manager;
- package/install state;
- network configuration;
- log output;
- resource usage abstraction.

Perintah hanya boleh memberi hasil yang sesuai dengan state. Contoh `systemctl status nginx` membaca status service Nginx pada host virtual terkait, bukan menampilkan teks statis.

### 3.5 Service dan application runtime
Contoh layanan masa depan:
- SSH
- Nginx
- Docker
- PostgreSQL
- Redis
- Prometheus
- Grafana
- HAProxy

Setiap service mendefinisikan:
- kebutuhan host/OS;
- status lifecycle;
- port/interface;
- konfigurasi;
- dependency;
- resource profile abstrak;
- health check;
- log/event yang relevan.

### 3.6 Monitoring
Monitoring membaca metrik dari simulasi:
- CPU/RAM/storage usage;
- interface/link state;
- service health;
- uptime;
- resource pressure.

Dashboard tidak boleh menghasilkan metrik independen yang bertentangan dengan Simulation Core.

## 4. Command, query, dan event

Pola yang disarankan:
- **Command:** meminta perubahan, misalnya `InstallRam`, `ConnectCable`, `PowerOnServer`, `InstallService`.
- **Validation:** memastikan prasyarat dan aturan terpenuhi.
- **State transition:** menerapkan perubahan.
- **Event:** melaporkan fakta yang sudah terjadi, misalnya `CableDisconnected`, `HostBootFailed`, `ServiceBecameUnavailable`.
- **Query:** membaca kondisi tanpa mengubahnya.

Command yang gagal harus menghasilkan error domain yang dapat dipahami dan diuji.

## 5. Contoh alur end-to-end

`ConnectCable(server.nic_1, switch.port_4)`:
1. Validasi kedua endpoint ada.
2. Validasi tipe interface/port dan kondisi kabel.
3. Buat link pada network topology.
4. Hitung link state.
5. Terbitkan event perubahan link.
6. Perbarui konektivitas host.
7. Evaluasi dependency service yang terdampak.
8. Monitoring menerima perubahan metrik/event.
9. UI memperbarui visual kabel dan indikator.

## 6. Tingkat fidelitas simulasi

Gunakan tiga tingkat:
- **Tier 1 — Gameplay-valid:** abstraksi sederhana, tetapi konsisten dan dapat diuji.
- **Tier 2 — Technically representative:** aturan lebih dekat dengan perilaku nyata dan memiliki konfigurasi bermakna.
- **Tier 3 — Deep simulation:** detail lanjutan hanya jika berdampak pada gameplay dan dapat dipertanggungjawabkan.

Rilis awal sebaiknya mengutamakan Tier 1–2. Hindari kompleksitas Tier 3 sebelum loop utama terbukti menyenangkan.

## 7. Batas modul

- Hardware Simulation
- Power Simulation
- Network Simulation
- Virtual OS
- Service Runtime
- Monitoring
- Job Validation

Modul berkomunikasi melalui kontrak domain/event, bukan mengakses struktur internal satu sama lain secara langsung.

## 8. Pengujian wajib

- Komponen kompatibel dan tidak kompatibel.
- Kondisi pemasangan tidak lengkap.
- PSU tidak memenuhi kebutuhan model.
- Kabel terhubung/terputus.
- Link down memengaruhi host.
- Service dependency gagal saat prasyarat hilang.
- Command OS membaca state yang benar.
- Monitoring konsisten dengan source state.
- Save/load mempertahankan identitas dan state simulasi.
