# PDU Rack 1U — APC AP7921B (asset game 3D)

PDU horizontal 1U, dibuat dengan Three.js, diekspor ke GLB. Kabel **bukan** bagian dari asset ini.

## Cari cepat

| Mau apa | Lihat |
|---|---|
| Pindah atau ubah ukuran komponen depan | `layout` di `src/main.js` |
| Ubah casing, kuping rak, stiker, panel belakang | `src/main.js` |
| Ubah kondisi (preview) | `src/pdu-controls.js` |
| Ubah kondisi (game) | `src/presentation/world/pdu_controller.gd` |
| Ubah panel uji | `index.html` |

## Menjalankan

```bash
npx vite --host 127.0.0.1
```

## Aturan model

- Satuan milimeter, root diskalakan 0,001. Depan menghadap +Z.
- Bodi 445 × 44 × 108 mm, lebar total dengan kuping rak 482,6 mm.
- Komponen di `layout` tidak boleh tumpang tindih (error saat dimuat).
- Jangan ganti nama node tanpa memperbarui controller Three.js dan `src/presentation/world/pdu_controller.gd`.
- Jangan tambahkan kabel atau colokan.

## Node di GLB

| Node | Isi |
|---|---|
| `Outlet_1_LED` … `Outlet_8_LED` | LED outlet |
| `LED_Load`, `LED_Network_Status`, `LED_Link` | LED panel |
| `LCD_Glass`, `LCD_D0_a` … `LCD_D2_g`, `LCD_DP` | layar arus |
| `Outlet_1_Socket` … `Outlet_8_Socket` | titik pasang kabel output |
| `Inlet_Socket`, `Ethernet_Socket`, `Serial_Socket` | titik pasang lain |

Semua segmen LCD ada di GLB. Panggil controller saat game mulai, kalau tidak layar menampilkan semua segmen.

## Kondisi dan mekanisme

Ada 5 hal yang diatur **sendiri-sendiri**. Controller hanya mengubah tampilan; ia tidak saling menghitung antar bagian.

| Bagian | Pertanyaan yang dijawab | Terlihat di | Nilai awal |
|---|---|---|---|
| Daya | PDU dapat listrik? | semua LED dan LCD | mati |
| Outlet | outlet ini dinyalakan? | LED di atas tiap outlet | semua ON |
| Arus | seberapa berat beban? | LCD dan LED `LOAD` | 0 A |
| Jaringan | pengaturan IP beres? | LED `STATUS` | IP valid |
| Link | kabel Ethernet tersambung, secepat apa? | LED `LINK` | tidak terhubung |

**Jaringan bukan Link.** "IP valid" berarti pengaturan TCP/IP sah, bukan berarti kabel tersambung. Sambungan fisik ditunjukkan oleh `LINK`.

### Nama kondisi

| Arti | JavaScript | GDScript | Tampilan saat daya hidup |
|---|---|---|---|
| Mati | `setPower('off')` | `Power.OFF` | semua padam |
| Booting | `setPower('booting')` | `Power.BOOTING` | `STATUS` bergantian hijau/oranye cepat |
| Hidup | `setPower('on')` | `Power.ON` | sesuai kondisi di bawah |
| IP valid | `setNetwork('ok')` | `Net.OK` | `STATUS` hijau |
| Tanpa IP valid | `setNetwork('no-ip')` | `Net.NO_IP` | `STATUS` hijau berkedip |
| Sedang minta IP (DHCP) | `setNetwork('dhcp')` | `Net.DHCP` | `STATUS` hijau/oranye bergantian, lambat |
| Kerusakan hardware | `setNetwork('fault')` | `Net.FAULT` | `STATUS` oranye |
| Tidak terhubung | `setLink('none')` | `Link.NONE` | `LINK` padam |
| Tersambung 10 Mbps | `setLink('link-10')` | `Link.LINK_10` | `LINK` hijau |
| Tersambung 100 Mbps | `setLink('link-100')` | `Link.LINK_100` | `LINK` oranye |
| Ada lalu lintas data | `setLink('activity')` | `Link.ACTIVITY` | `LINK` oranye berkedip |
| Beban normal (< 12 A) | `setCurrent(a)` | `set_current(a)` | `LOAD` hijau |
| Peringatan (12 sampai < 16 A) | `setCurrent(a)` | `set_current(a)` | `LOAD` kuning |
| Kelebihan (≥ 16 A) | `setCurrent(a)` | `set_current(a)` | `LOAD` merah berkedip |

### Mekanisme

- **Booting** berlangsung 4 detik lalu otomatis menjadi hidup. `setPower('on')` langsung hidup tanpa booting.
- **Saat booting:** LED outlet yang ON sudah menyala dan outlet sudah berlistrik; LCD, `LOAD`, dan `LINK` masih padam.
- **Saat mati:** kondisi outlet, arus, jaringan, dan link tetap tersimpan, lalu tampil lagi saat dihidupkan.
- **Outlet berlistrik** hanya jika daya bukan mati **dan** outlet ON (`is_outlet_live(n)` di Godot).
- **LED outlet hijau** berarti outlet berlistrik, bukan berarti ada kabel tercolok.
- **Beban kelebihan** hanya peringatan. Asset ini tidak mematikan outlet otomatis.

### Tanggung jawab game

Controller tidak tahu ada kabel atau perangkat apa. Logika game harus mengatur ini:

| Kejadian di game | Yang harus dipanggil |
|---|---|
| Kabel input dicabut | daya `off` |
| Kabel input dipasang | daya `booting` |
| Kabel Ethernet dicabut | link `none` |
| Kabel Ethernet dipasang | link `link-10` atau `link-100` |
| Perangkat dicolok, dicabut, atau outlet diubah | hitung ulang total arus dari outlet yang berlistrik, lalu `setCurrent` |

Mematikan outlet **tidak** otomatis menurunkan angka arus.

```gdscript
# device_amps: nomor outlet -> arus perangkat yang tercolok, dikelola game
func refresh_load(pdu, device_amps: Dictionary) -> void:
    var total := 0.0
    for number in device_amps:
        if pdu.is_outlet_live(number):
            total += device_amps[number]
    pdu.set_current(total)
```

### Membaca kondisi

- JavaScript: `pdu.getState()` (termasuk `load`) dan `pdu.onChange(fn)`.
- Godot: properti `power`, `net`, `link`, `amps`, `outlets` (indeks 0 = outlet 1), dan sinyal `state_changed`.

### Belum ada fungsinya

Tombol `CONTROL`, tombol `RESET`, dan port `SERIAL` hanya bentuk. Di unit asli, Reset mengulang antarmuka manajemen tanpa memengaruhi outlet.

## Panduan teks tutorial

| Tulis | Jangan tulis |
|---|---|
| "LED STATUS hijau: pengaturan IP sudah valid." | "LED STATUS hijau: sudah terhubung ke internet." |
| "LED LINK menunjukkan sambungan kabel jaringan." | "LED LINK menunjukkan outlet aktif." |
| "LED outlet hijau: outlet dialiri listrik." | "LED outlet hijau: ada perangkat tercolok." |
| "LCD menunjukkan arus total dalam ampere." | "LCD menunjukkan tegangan." |
| "LED LOAD merah berkedip: beban berlebih, kurangi perangkat." | "PDU akan mati otomatis." |

Angka 12 A, 16 A, dan lama booting 4 detik adalah aturan game. Jangan disebut sebagai spesifikasi unit asli di tutorial.

## Panduan untuk agent

- Jangan menambah kondisi atau arti LED tanpa sumber. Kalau itu aturan game, tandai sebagai aturan game.
- Kalau kondisi diubah, samakan `src/pdu-controls.js`, `pdu_controller.gd`, dan README ini.

## Pemakaian Godot

Scene prefab `res://scenes/interactables/sm_pdu_ap7921b_01.tscn` memakai controller ini. API publiknya `set_power`, `set_outlet`, `set_current`, `set_network`, `set_link`, `is_outlet_live`, dan `get_socket`.

## Status verifikasi

- Ukuran bodi dari datasheet. **Posisi, ukuran detail, stiker, dan panel belakang masih perkiraan**, belum dicocokkan dengan foto unit asli.
- `src/presentation/world/pdu_controller.gd` dan prefab `scenes/interactables/sm_pdu_ap7921b_01.tscn` diuji memuat di Godot 4.8 dan nama node controller cocok dengan GLB.

## Referensi

- [Datasheet AP7921B](https://www.mouser.com/datasheet/3/187/11/AP7921B_document.pdf)
- [Panduan Rack PDU: arti LED](https://inquirecontent2.ingrammicro.com/User-Manual/1028856537.pdf)
- [Review AP7921B](https://www.servethehome.com/schneider-electric-apc-ap7921b-switched-1u-pdu-review/)
