# Repository Structure

## 1. Prinsip

- Pisahkan domain, simulasi, gameplay orchestration, presentation, data, dan infrastructure.
- Struktur folder mengikuti batas tanggung jawab, bukan sekadar tipe file.
- Hindari folder `utils` menjadi tempat menumpuk kode yang tidak memiliki domain jelas.
- Scene dan script visual tidak boleh menjadi tempat aturan simulasi inti.

## 2. Repository structure

```text
project-root/
├── .editorconfig
├── .gitattributes
├── .gitignore
├── .mcp.json                 # dev tooling lokal
├── icon.svg
├── export_presets.cfg        # preset export Android
├── project.godot
├── build/                    # output export APK/build lokal (abaikan di Git)
├── CHANGELOG/
├── docs/
│   ├── README.md
│   ├── GDD.md
│   ├── TAD.md
│   ├── SIMULATION_ARCHITECTURE.md
│   ├── PERFORMANCE.md
│   ├── ASSET_PIPELINE.md
│   ├── STRUCTURE.md
│   ├── RULES.md
│   ├── IMPLEMENTATION.md
│   ├── ROADMAP.md
│   ├── QA_TESTING.md
│   └── task.md
├── addons/
│   ├── godot_mcp_toolkit/    # dev tooling
│   └── gdUnit4/              # v7.0.0 (test runner)
├── reports/                  # output laporan test GdUnit4 (abaikan di Git)
├── assets/
│   ├── models/
│   ├── materials/
│   ├── textures/
│   ├── animations/
│   ├── audio/
│   └── fonts/
├── data/
│   ├── hardware/
│   ├── jobs/
│   ├── services/
│   ├── economy/
│   └── localization/
├── scenes/
│   ├── world/
│   ├── locations/
│   ├── player/
│   ├── interactables/
│   └── ui/
├── src/
│   ├── core/
│   │   ├── domain/
│   │   ├── application/
│   │   └── infrastructure/
│   ├── simulation/
│   │   ├── hardware/
│   │   ├── power/
│   │   ├── network/
│   │   ├── virtual_os/
│   │   ├── services/
│   │   └── monitoring/
│   ├── gameplay/
│   │   ├── interaction/
│   │   ├── jobs/
│   │   ├── inventory/
│   │   ├── career/
│   │   └── economy/
│   ├── presentation/
│   │   ├── world/
│   │   ├── camera/
│   │   ├── animation/
│   │   ├── audio/
│   │   └── ui/
│   └── platform/
│       └── android/
├── tests/
│   ├── unit/
│   ├── integration/
│   └── gameplay/
└── tools/
```

## 3. Folder responsibilities

- `src/core/domain`: entity, value object, domain rules, contracts.
- `src/core/application`: use cases and orchestration.
- `src/core/infrastructure`: persistence, logging, adapters.
- `src/simulation`: technical state engines and rules.
- `src/gameplay`: player-facing game systems such as jobs and inventory.
- `src/presentation`: 3D/UI/audio representation.
- `data`: content definitions and balance data.
- `scenes`: Godot scene files and composition.
- `tests`: automated tests grouped by scope.

## 4. Naming

- Gunakan `snake_case` untuk file dan fungsi GDScript.
- Gunakan `PascalCase` untuk class/type sesuai konvensi Godot.
- ID data stabil dan tidak bergantung pada display name.
- Hindari nama generik seperti `manager.gd` tanpa domain yang jelas.

## 5. Evolution

Struktur ini adalah usulan awal. Jangan membuat seluruh folder kosong sekaligus. Buat modul saat ada kebutuhan nyata, dan revisi dokumen sebelum memindahkan banyak file.
