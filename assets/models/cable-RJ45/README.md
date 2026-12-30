# Kabel Patch RJ45 (Cat6 UTP)

## File
| File | Fungsi |
|---|---|
| `index.html` | pratinjau dan ekspor GLB |
| `src/rj45-cable.js` | model konektor dan kabel (`createPlug`, `createPatchCord`) |
| `rj45_cable.gd` | kabel dinamis di Godot |

## Ukuran (mm)
| Bagian | Ukuran |
|---|---|
| Konektor 8P8C (lebar × tinggi × panjang) | 11,68 × 8 × 22 |
| Jarak antar kontak | 1,02 |
| Diameter kabel | 6 |
| Tekukan minimum (4× diameter) | 24 |
| Konektor masuk ke port | 12 (nilai model) |

Boot dan latch adalah perkiraan bentuk, bukan dari satu merek tertentu.

## Panjang
`0.5` `1` `1.5` `2` `3` `5` meter, diukur dari ujung konektor ke ujung konektor.
Jaket kabel = panjang − 84 mm.

Saran pakai di game: port ke port satu rak 0,5–1 m, antar rak atau ke lantai 3–5 m.

## Urutan kabel
| Pin | T568B | T568A |
|---|---|---|
| 1 | putih-oranye | putih-hijau |
| 2 | oranye | hijau |
| 3 | putih-hijau | putih-oranye |
| 4 | biru | biru |
| 5 | putih-biru | putih-biru |
| 6 | hijau | oranye |
| 7 | putih-cokelat | putih-cokelat |
| 8 | cokelat | cokelat |

- **Straight**: kedua ujung T568B.
- **Crossover**: satu ujung T568A, satu T568B.
- Switch dengan Auto-MDIX bisa link dengan keduanya.

## Kondisi
| Kondisi | Tampilan | Efek |
|---|---|---|
| `baik` | normal | bisa link |
| `latch-patah` | latch ujung A hilang | bisa link, lepas tanpa tekan latch |
| `putus` | jaket terpotong di tengah | tidak bisa link |

Aturan `latch-patah` adalah penyederhanaan untuk game.

## Pakai di Godot
1. Ekspor **konektor** (`rj45_plug.glb`) untuk tiap warna yang dipakai.
2. Buat node `Node3D`, pasang script `rj45_cable.gd`.
3. Isi `plug_scene`, `length`, `color` (warna jaket), `crossover`, `floor_y`.

```gdscript
var port1 = switch_node.find_child("Port_1_Socket", true, false)
var port2 = switch_node.find_child("Port_2_Socket", true, false)

if kabel.plug_in(0, port1) and kabel.plug_in(1, port2, true):  # true: port genap switch 24
    print(kabel.can_link())  # true
```

| Fungsi | Hasil |
|---|---|
| `plug_in(end, socket, flip)` | `false` jika ujung terisi, port sama, atau kabel kurang panjang |
| `unplug(end, latch_pressed)` | `false` jika latch belum ditekan |
| `hold(end, node)` | konektor mengikuti node (tangan pemain); `false` jika masih terpasang |
| `release(end)` | lepas dari tangan, konektor jatuh |
| `wake()` | jalankan lagi simulasi yang sudah berhenti |
| `set_condition(nilai)` | `baik`, `latch-patah`, `putus` |
| `can_link()` | kedua ujung terpasang dan tidak putus |
| signal `changed` | ada perubahan kabel |
| signal `taut(end)` | ujung yang dipegang tertahan, kabel sudah mentok |

`flip`: switch 24 port genap = `true`; port lain dan PDU = `false`.

### Menghubungkan ke LED switch
Kabel tidak menyalakan LED sendiri. Saat `changed`, baca `can_link()`, lalu atur status port lewat controller switch (`link` atau `no-link`).

## Catatan tutorial (keamanan)
1. Tekan latch, baru cabut. Pegang konektornya, jangan tarik kabelnya.
2. Pasang sampai berbunyi klik.
3. Jangan tekuk lebih tajam dari radius 24 mm, jangan diikat terlalu kencang.

## Batasan
- Badan kabel disimulasikan seperti tali dan berhenti sendiri saat sudah diam.
- Tabrakan hanya dengan lantai (`floor_y`). Kabel bisa menembus rak, perangkat, atau kabel lain.
- Ekspor "kabel utuh" bentuknya tetap (gulungan), hanya untuk pajangan.
- Sudah diuji di Godot 4.8 di Linux, belum di laptop target (Intel HD 620).
