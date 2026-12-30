# Kabel Daya C13–C14

## File
| File | Fungsi |
|---|---|
| `index.html` | pratinjau dan ekspor `power_plugs.glb` |
| `src/power-cable.js` | model konektor |
| `power_cable.gd` | kabel dinamis di Godot |
| `rj45_cable.gd` | simulasi kabel, dipakai bersama. **Cukup satu salinan di project** |

## Ujung kabel
| Ujung | Nama | Bentuk | Masuk ke |
|---|---|---|---|
| 0 | C14 | pin di dalam selubung | `Outlet_1_Socket` … `Outlet_8_Socket` (PDU) |
| 1 | C13 | tiga lubang | `Power_Socket` (switch) |

Rating C13/C14: 10 A, 250 V.

## Ukuran
Panjang `0.5` `1` `1.5` `2` `3` m, ujung ke ujung. Jaket = panjang − 130 mm.
Diameter kabel 7 mm, tekukan minimum 35 mm, dan ukuran badan konektor adalah nilai model (perkiraan), bukan gambar teknik standar.

## Pakai di Godot
1. Ekspor `power_plugs.glb` (satu file, isinya dua konektor).
2. Buat `Node3D`, pasang `power_cable.gd`, isi `plug_scene` dan `length`.

```gdscript
var outlet = pdu_node.find_child("Outlet_1_Socket", true, false)
var inlet = switch_node.find_child("Power_Socket", true, false)

kabel.hold(0, tangan)
kabel.plug_in(0, outlet)   # C14 ke PDU
kabel.plug_in(1, inlet)    # C13 ke switch
print(kabel.can_power())   # true
```

| Fungsi | Hasil |
|---|---|
| `plug_in(end, socket)` | `false` jika ujung salah, sudah terisi, atau kabel kurang panjang |
| `pull(end)` | cabut |
| `hold(end, node)` / `release(end)` | dipegang pemain / dilepas |
| `set_condition(nilai)` | `baik`, `terkelupas`, `putus` |
| `can_power()` | kedua ujung terpasang dan kondisi `baik` |
| signal `changed`, `taut(end)` | ada perubahan / kabel mentok |

### Menghubungkan ke switch dan PDU
Kabel tidak menyalakan apa pun sendiri. Saat `changed`, switch hidup hanya jika `can_power()` benar **dan** outlet PDU tersebut menyala. Atur lewat controller masing-masing.

## Catatan tutorial (keamanan)
1. Jangan pakai kabel yang terkelupas. Ganti, jangan dilakban.
2. Matikan sumber listrik sebelum menangani kabel rusak.
3. Cabut dengan memegang badan konektor, jangan tarik kabelnya.
4. Perhatikan total beban PDU.

`terkelupas` tidak bisa menyalakan perangkat: ini aturan game, supaya pemain mengganti kabelnya.

## Batasan
- Tabrakan hanya dengan lantai. Kabel bisa menembus rak dan perangkat.
- Input PDU (C20) belum punya kabelnya.
