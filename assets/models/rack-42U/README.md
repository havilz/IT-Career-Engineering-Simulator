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

Urutan wajib: **terkunci ↔ tertutup ↔ terbuka**. Melompat dari terkunci ke terbuka (atau sebaliknya) ditolak dan mengembalikan `false`. Pintu belakang terdiri dari dua daun yang bergerak bersamaan.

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

- Arahkan ke gagang depan/belakang dan tekan `E` berulang untuk urutan `LOCKED → CLOSED → OPEN → CLOSED_AFTER_OPEN → LOCKED`: buka kunci, buka pintu, tutup pintu, lalu kunci. Area bidik mengikuti node gagang ketika pintu bergerak dan diperbesar agar lebih mudah dipilih.
- Arahkan ke panel kiri/kanan lalu tekan `E` untuk melepas atau memasangnya kembali.
- Untuk memasang perangkat, ambil switch 24-port atau PDU dengan `G`, buka pintu sisi yang dipakai, arahkan ke rack, lalu tekan `E` untuk masuk mode pemasangan. Ghost perangkat akan snap ke U kosong paling atas. Scroll mouse atau geser vertikal pada area pandang untuk memilih U (Page Up/Page Down juga tersedia); `E` memasang dan `G` membatalkan. Slot terisi dilewati saat memilih U.
- Arahkan ke perangkat yang terpasang lalu tekan `G` untuk melepasnya dari rack ke tangan.
- Switch 8-port tidak dapat dipasang langsung karena panjangnya 268 mm; perlu tray atau bracket.

## Status verifikasi

- Ukuran luar sesuai datasheet. Posisi rail, pintu, gagang, roda, dan panel masih perkiraan.
- `src/presentation/world/rack_controller.gd` dipakai oleh prefab `scenes/interactables/sm_server_rack_42u_01.tscn`. Target interaksi rack mencakup pintu, panel, dan slot; pemasangan game memakai mode ghost agar player tidak perlu membidik slot kecil satu per satu.
