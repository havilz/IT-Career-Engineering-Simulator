# Cisco Catalyst C1000-8T-2G-L (asset game 3D)

Model switch dibuat dengan Three.js, diekspor ke GLB, dan dipakai di game. Kabel **bukan** bagian dari asset ini.

## Cari cepat


| Mau apa                                 | Lihat                                                                             |
| --------------------------------------- | --------------------------------------------------------------------------------- |
| Pindah atau ubah ukuran komponen        | `componentLayout` di `src/server.js`                                              |
| Ubah bentuk port                        | `createRJ45()`, `createSFP()`, `createUSB()`, `createCavity()` di `src/server.js` |
| Ubah LED port                           | `createPortLed()` di `src/server.js`                                              |
| Ubah panel belakang                     | blok `for` untuk `side === 'rear'` di `src/server.js`                             |
| Ubah kondisi switch atau port (preview) | `src/switch-controls.js`                                                          |
| Ubah kondisi switch atau port (game)    | `src/presentation/world/switch_controller.gd`                                     |
| Ubah tombol dan panel uji               | `index.html` dan bagian "Panel uji" di `src/server.js`                            |


## Struktur

```text
index.html              halaman preview
src/server.js           geometri, layout, preview, ekspor (bukan server, jalan di browser)
src/switch-controls.js  controller kondisi untuk Three.js
src/presentation/world/switch_controller.gd  controller kondisi untuk Godot 4
reference-front.jpg     foto overlay, di-crop pas di tepi panel depan

```

## Menjalankan dan ekspor

```bash
npx vite --host 127.0.0.1

```

Three.js 0.170.0 diambil dari CDN, jadi perlu internet. Tombol **Tampak depan** menampilkan overlay foto. Tombol **Ekspor model .glb** mengunduh asset.

## Aturan model

- Satuan penulisan: **milimeter**. Ukuran casing 268 × 185 × 44 mm, tanpa kuping rack.
- Root diskalakan 0,001 (menjadi meter).
- Panel depan menghadap +Z.
- Koordinat layout: `x`, `y` dari pojok kiri bawah panel. Untuk panel belakang, kiri berarti dilihat dari belakang.
- Komponen tidak boleh tumpang tindih atau keluar panel (`validateLayout()` akan melempar error).
- Ukuran casing dicek saat dimuat, toleransi 0,2 mm.
- Port RJ45 dan SFP memakai rongga tertutup agar tidak tembus ke dalam casing.
- LED port harus berada di depan bezelnya, kalau tidak LED tidak terlihat.
- Tidak ada port USB mini-B (lihat Referensi).

## Nama node di GLB

Controller mencari node berdasarkan nama. **Jangan ganti nama tanpa memperbarui kedua controller.** Hindari spasi pada nama ini.


| Node                                      | Isi                          |
| ----------------------------------------- | ---------------------------- |
| `SYST_LED`                                | LED sistem                   |
| `Port_1_Link_LED` … `Port_10_Link_LED`    | LED port RJ45                |
| `Port_9_SFP_LED`, `Port_10_SFP_LED`       | LED slot SFP                 |
| `Port_1_Socket` … `Port_10_Socket`        | titik pasang kabel RJ45      |
| `Port_9_SFP_Socket`, `Port_10_SFP_Socket` | titik pasang modul/kabel SFP |


Port 1–8 adalah port data. Port 9–10 adalah combo: satu port logis, pakai RJ45 **atau** SFP.

## Kondisi


| Switch    | LED SYST                                                        |
| --------- | --------------------------------------------------------------- |
| `off`     | mati                                                            |
| `booting` | hijau berkedip, menjadi `on` setelah 4 detik (angka untuk game) |
| `on`      | hijau                                                           |
| `fault`   | amber                                                           |



| Port                                      | LED saat switch `on` |
| ----------------------------------------- | -------------------- |
| `link`                                    | hijau                |
| `activity`                                | hijau berkedip       |
| `empty`, `no-link`, `disabled`, `blocked` | mati                 |


## Pemakaian

Three.js:

```js
import { createSwitchController } from './src/switch-controls.js';

const sw = createSwitchController(gltf.scene);
sw.setPower('on');
sw.setPort(1, 'activity');
sw.setPort(9, 'link', { media: 'sfp' });
sw.update(delta); // panggil tiap frame

```

Godot 4 (controller dipasang pada root prefab `SM_NetworkSwitch_01`):

```gdscript
var sw: NetworkSwitchController = $SM_NetworkSwitch_01
sw.set_power(NetworkSwitchController.Power.ON)
sw.set_port(1, NetworkSwitchController.Port.ACTIVITY)
sw.set_port(9, NetworkSwitchController.Port.LINK, true) # true = SFP

var socket: Node3D = sw.get_socket(1)
socket.add_child(kabel)

```

## Panduan untuk agent

- Baca bagian "Aturan model" dan "Nama node di GLB" sebelum mengubah kode.
- Kalau kondisi diubah, samakan `src/switch-controls.js`, `src/presentation/world/switch_controller.gd`, dan README ini.
- Jangan tambahkan mesh kabel ke asset ini.
- Jangan menebak posisi komponen. Cocokkan dengan foto referensi, dan tandai yang masih perkiraan.

## Status verifikasi

- Posisi komponen depan dan belakang masih **perkiraan**, belum dicocokkan per komponen dengan foto unit asli.
- `src/presentation/world/switch_controller.gd` dan prefab `scenes/interactables/sm_network_switch_01.tscn` diuji memuat di Godot 4.8; controller menemukan 13 node LED serta soket RJ45 port 1 dan soket SFP port 9.

## Referensi

- [Panduan hardware Cisco Catalyst 1000 (8 dan 16 port)](https://www.cisco.com/c/en/us/td/docs/switches/lan/catalyst1000/hardware/installation/8_16_port_hig/b_c1000_8_16_hig/product_overview.html)
- [Penghapusan port console mini-USB](https://www.cisco.com/c/en/us/support/docs/smb/switches/Cisco-Business-Switching/kmgmt3430-removal-of-mini-usb-console-port-catalyst1000-cbs.html): Catalyst 1000 mulai VID V02 tidak lagi punya port mini-USB.
