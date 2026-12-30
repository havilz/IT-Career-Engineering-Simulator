# Rak Server 42U (asset game 3D)

Rak tertutup 19 inci, 42U. Ukuran luar 600 × 1070 × 1991 mm (lebar × dalam × tinggi), acuan APC NetShelter SX AR3100. Bentuk detailnya disederhanakan.

## File

| File | Isi |
|---|---|
| `src/main.js` | geometri, preview, ekspor |
| `src/rack-controls.js` | controller preview (Three.js) |
| `src/presentation/world/rack_controller.gd` | controller game (Godot 4) |
| `index.html` | panel uji |

Menjalankan: `npx vite --host 127.0.0.1`

## Aturan model

- Titik asal di **lantai, tengah rak**. Depan menghadap +Z. Satuan mm, root diskalakan 0,001.
- 1U = 44,45 mm. **U1 paling bawah**, U42 paling atas.
- Rak diekspor tertutup, panel terpasang, tanpa perangkat.

## Node di GLB

| Node | Isi |
|---|---|
| `Slot_U1` … `Slot_U42` | titik pasang di rail depan, tengah U |
| `Slot_Rear_U1` … `Slot_Rear_U42` | titik pasang di rail belakang (perangkat menghadap belakang) |
| `Door_Front`, `Door_Rear_A`, `Door_Rear_B` | pivot pintu (di engsel) |
| `Handle_Front`, `Handle_Rear` | gagang (miring = tidak terkunci) |
| `Panel_Left`, `Panel_Right` | panel samping yang bisa dilepas |

## Mekanisme pintu

| Kondisi | JavaScript / GDScript | Tampilan |
|---|---|---|
| Terkunci (awal) | `locked` / `Door.LOCKED` | tertutup, gagang tegak |
| Tertutup, tidak terkunci | `closed` / `Door.CLOSED` | tertutup, gagang miring |
| Terbuka | `open` / `Door.OPEN` | pintu berayun keluar |

Alur: **LOCKED ↔ CLOSED ↔ OPEN**. Bidik gagang untuk mengunci atau membuka kunci saat pintu tertutup. Bidik daun pintu untuk membuka atau menutupnya; pintu yang terkunci harus dibuka kuncinya melalui gagang lebih dulu. Pintu depan dan belakang punya state terpisah. Pintu belakang terdiri dari dua daun yang bergerak bersamaan.

## Memasang perangkat

| Asset | `earOffset` (mm) | Catatan |
|---|---|---|
| PDU 1U | 51 | pasang di belakang, outlet searah colokan daya switch |
| Switch C1000-24T | 117 | langsung di rail |
| Switch C1000-8T (268 mm) | tidak bisa langsung | butuh tray atau bracket (belum ada) |

```js
const rack = createRackController(rackGltf.scene);
rack.setDoor('front', 'closed'); rack.setDoor('front', 'open');
rack.install(switchGltf.scene, 40, { earOffset: 117 });
rack.install(pduGltf.scene, 40, { earOffset: 51, side: 'rear' });
rack.update(delta); // tiap frame
```

```gdscript
rack.set_door("front", rack.Door.CLOSED)
rack.set_door("front", rack.Door.OPEN)
rack.install(switch_node, 40, 117.0)
rack.install(pdu_node, 40, 51.0, "rear")
```

Sisi bawaan `install` adalah depan. Depan dan belakang dihitung terpisah, jadi satu nomor U bisa diisi di kedua sisi (controller tidak memeriksa tabrakan kedalaman).

`install` mengembalikan `false` jika slot sudah terisi atau di luar rak. Controller **tidak** memeriksa apakah pintu terbuka; itu aturan game. Pasang controller perangkat (LED) seperti biasa, terpisah dari rak.

## Interaksi di game

Prefab `res://scenes/interactables/sm_server_rack_42u_01.tscn` memakai controller dari `Rack-42U/rack_controller.gd`, yang disalin ke `src/presentation/world/rack_controller.gd`.

- Di world, tombol `Interaksi` / `E` membuka tampilan rack dan tidak mengubah state pintu. Kamera memilih sisi berdasarkan posisi karakter; tombol sisi di header memutar tampilan depan/belakang.
- Pada cabinet, tampilan penuh memperlihatkan daun pintu dan gagang. Sentuh gagang untuk mengunci/membuka kunci, atau sentuh daun pintu untuk membuka jika sudah tidak terkunci. Setelah animasi buka selesai, kamera menampilkan sekitar 12U; slider U1–U42 di tepi dan geser vertikal mengubah rentang yang terlihat. `Tutup pintu` menutup daun dan kembali ke tampilan penuh; `Kembali` keluar tanpa mengubah state pintu.
- Varian `OPEN_RACK` langsung membuka tampilan sekitar 12U. Selama zoom, karakter, analog, reticle, dan panel dunia disembunyikan.
- Panel samping cabinet permanen dan tidak memiliki area interaksi. Varian `OPEN_RACK` menyembunyikan panel samping, daun pintu, serta gagangnya.
- Mekanisme pemasangan perangkat masih memakai mode ghost lama; alurnya akan diperbarui pada bagian D.
- Arahkan ke perangkat yang terpasang lalu tekan `G` untuk melepasnya dari rack ke tangan.
- Switch 8-port tidak dapat dipasang langsung karena panjangnya 268 mm; perlu tray atau bracket.

## Status verifikasi

- Ukuran luar sesuai datasheet. Posisi rail, pintu, gagang, roda, dan panel masih perkiraan.
- `src/presentation/world/rack_controller.gd` dipakai oleh prefab `scenes/interactables/sm_server_rack_42u_01.tscn`. Area interaksi rack mencakup gagang, pintu, dan slot U; panel samping cabinet tidak interaktif.
