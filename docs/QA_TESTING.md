# QA & Testing Strategy

## 1. Tujuan

Menjaga konsistensi simulasi, mencegah regression, dan memvalidasi pengalaman pada perangkat Android.

## 2. Test levels

### Unit tests
Untuk aturan domain yang dapat diuji tanpa scene:
- hardware compatibility;
- power requirement validation;
- slot/port constraints;
- job requirement evaluation;
- economy calculations;
- save schema validation;
- OS command parsing and state transitions.

### Integration tests
Untuk interaksi antar-modul:
- hardware assembly → boot eligibility;
- cable connection → network link state;
- network link down → service dependency;
- service state → monitoring metrics;
- job completion → reward and progression;
- save/load → restored simulation state.

### Gameplay tests
Validasi alur pemain:
- menerima job;
- mengambil komponen;
- merakit server;
- memasang ke rack;
- menghubungkan power dan LAN;
- memasang OS;
- menjalankan service;
- menyelesaikan job.

### Device/performance tests
- Android install, launch, resume, suspend.
- Touch input and different aspect ratios.
- Frame time under representative scenes.
- Memory use and growth over 30–60 minutes.
- Thermal throttling.
- Scene transitions and asset unloading.

## 3. Test data

Gunakan fixture yang eksplisit:
- valid hardware configuration;
- incompatible CPU/motherboard;
- unsupported RAM type;
- insufficient modeled power capacity;
- disconnected network link;
- missing OS/service dependency;
- corrupted/older save file.

Jangan membuat test bergantung pada urutan eksekusi yang tidak dijamin.

## 4. Bug report template

- Title
- Build/version
- Device/Android version
- Steps to reproduce
- Expected result
- Actual result
- Logs/screenshots
- Frequency
- Severity
- Related system

## 5. Release gate

Sebelum build dianggap layak:
- automated tests lulus;
- tidak ada crash blocker yang diketahui;
- critical gameplay flow lulus;
- save/load diuji;
- Android build diuji pada perangkat fisik;
- performa dan keterbatasan dicatat;
- dokumentasi versi diperbarui.

## 6. Quality tools

- GdUnit4 untuk automated tests (`addons/gdUnit4`, versi `v7.0.0`, commit `0cd4eb79228fb36f61200905fa4c02afc8cfee10`).
- Godot debugger/profiler.
- Android logcat dan profiling tools.
- Static analysis/lint yang kompatibel dengan versi GDScript/toolchain yang dipakai.
- Manual test checklist untuk interaksi 3D dan UX touch.

### Menjalankan unit & integration test (headless CLI)

Dari root repository (PowerShell):

```powershell
.\addons\gdUnit4\runtest.cmd --godot_binary "C:\Users\havil\Desktop\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe" --headless -a res://tests/unit -a res://tests/integration -c
```

- Output laporan XML/HTML ditulis ke folder `reports/` (tambahkan ke `.gitignore` saat setup Git di `P0-01`).
- Suite saat ini:
  - `res://tests/unit/test_smoke.gd`
  - `res://tests/unit/test_carry_interaction.gd`
  - `res://tests/unit/test_hardware_assembly.gd`
  - `res://tests/unit/test_rack_power_network.gd`
  - `res://tests/unit/test_virtual_os_services.gd`
  - `res://tests/unit/test_jobs_career_save.gd`
  - `res://tests/integration/test_assembly_persistence.gd`
  - `res://tests/integration/test_server_rack_pipeline.gd`
  - `res://tests/integration/test_full_vertical_slice.gd`
