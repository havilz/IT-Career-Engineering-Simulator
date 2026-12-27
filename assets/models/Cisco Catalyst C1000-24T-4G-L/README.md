# Cisco Catalyst C1000-24T-4G-L (asset game 3D)

Switch rak 1U, 24 port RJ45 + 4 slot SFP. Dibuat dengan Three.js, diekspor ke GLB. Kabel dan modul SFP **bukan** bagian dari asset ini.

## Cari cepat

| Mau apa | Lihat |
|---|---|
| Posisi dan ukuran komponen depan | `layout` di `src/main.js` |
| Casing, kuping rak, panel belakang | `src/main.js` |
| Kondisi (preview) | `src/switch-controls.js` |
| Kondisi (game) | `src/presentation/world/switch_controller_24.gd` |
| Panel uji | `index.html` |

Menjalankan: `npx vite --host 127.0.0.1`

## Ukuran

Bodi 444 × 240 × 44 mm (P × L × T). Dengan kuping rak, panjang 482,6 mm. Satuan milimeter, root diskalakan 0,001, depan menghadap +Z.

## Node di GLB

| Node | Isi |
|---|---|
| `SYST_LED` | LED sistem |
| `Port_1_Link_LED` … `Port_28_Link_LED` | LED port (25 sampai 28 = SFP) |
| `Port_1_Socket` … `Port_28_Socket` | titik pasang kabel atau modul |
| `Power_Socket`, `Console_Socket`, `USB_Socket` | titik pasang lain |

Port ganjil ada di baris atas, genap di baris bawah. LED port atas ada di atas port, LED port bawah ada di bawah port.

## Kondisi

| Switch | JavaScript / GDScript | LED SYST |
|---|---|---|
| Mati | `off` / `Power.OFF` | padam |
| Booting (4 detik, lalu normal) | `booting` / `Power.BOOTING` | hijau berkedip |
| Normal | `on` / `Power.ON` | hijau |
| Ada daya, tidak beroperasi normal | `fault` / `Power.FAULT` | amber |

| Port | JavaScript / GDScript | LED saat switch normal |
|---|---|---|
| Kosong | `empty` / `Port.EMPTY` | padam |
| Kabel ada, tidak ada link | `no-link` / `Port.NO_LINK` | padam |
| Terhubung | `link` / `Port.LINK` | hijau |
| Kirim atau terima data | `activity` / `Port.ACTIVITY` | hijau berkedip |
| Dimatikan admin | `disabled` / `Port.DISABLED` | padam |
| Diblokir STP | `blocked` / `Port.BLOCKED` | padam |

Mekanisme:
- Saat switch bukan `on`, semua LED port padam. Kondisi port tetap tersimpan.
- Switch tidak tahu ada kabel. Game yang memanggil `set_port` saat kabel dipasang atau dicabut.
- LED port tidak punya warna amber. Untuk tutorial, jangan sebut "port rusak berwarna kuning".
- Empat kondisi padam terlihat sama. Bedakan lewat UI game.

## Pemakaian

```js
const sw = createSwitchController(gltf.scene);
sw.setPower('booting');
sw.setPort(1, 'activity');
sw.update(delta); // tiap frame
```

```gdscript
var sw: NetworkSwitch24Controller = $SM_NetworkSwitch_24_01
sw.set_power(NetworkSwitch24Controller.Power.BOOTING)
sw.set_port(1, NetworkSwitch24Controller.Port.ACTIVITY)
var socket: Node3D = sw.get_socket("Port_1_Socket")
socket.add_child(kabel)
```

## Status verifikasi

- Ukuran bodi dan daftar komponen sesuai dokumen. **Posisi komponen, penomoran port, sirip pendingin, dan ventilasi samping masih perkiraan.**
- `src/presentation/world/switch_controller_24.gd` adalah controller Godot yang disertakan bersama aset. Prefab `scenes/interactables/sm_network_switch_24_01.tscn` diuji memuat di Godot 4.8; controller menemukan 29 node LED serta soket port 1 dan 28.

## Referensi

- [Cisco Catalyst 1000 24 dan 48 port: Product Overview](https://www.cisco.com/c/en/us/td/docs/switches/lan/catalyst1000/hardware/installation/24_48_port_hig/b_c1000_24_48_hig/product_overview.html)
