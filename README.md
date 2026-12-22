# TNS Script — Liquid Glass Dashboard v2.0

Struktur folder ini memisahkan dengan rapi antara **HUD** (tampilan/UI) dan **Scripts** (fitur/fungsi).

## Struktur Folder

```text
TNS_Script/
├── README.md                    # Panduan struktur folder ini
├── init.lua                     # Entry point utama (LocalScript) untuk menjalankan HUD & load semua script
├── hud/                         # Semua bagian UI / HUD
│   ├── config.lua               # Konfigurasi ukuran, batas, & palette warna
│   ├── state.lua                # State runtime, history telemetry, scene stats, & activity log
│   ├── utils.lua                # Helper UI (create, corner, stroke, padding, tween, makeGlassCard)
│   ├── shell.lua                # Window utama, sidebar, top bar, search, floating pill, drag & animasi
│   └── pages/                   # Masing-masing halaman di sidebar
│       ├── dashboard.lua        # Dashboard (4 KPI, Scene Breakdown, Telemetry Flow, Classes, Bubbles, Activity)
│       ├── monitors.lua         # FPS Monitor & Ping Monitor
│       ├── players.lua          # Player Monitor
│       ├── explorer.lua         # Workspace Explorer
│       ├── scripts.lua          # Halaman hub daftar script
│       ├── manager.lua          # Script Manager
│       └── settings.lua         # Settings
└── scripts/                     # Semua fitur / script (terpisah dari HUD)
    ├── registry.lua             # Daftar script yang tampil di halaman "Scripts"
    ├── fps_booster.lua          # Fitur FPS Booster & Visual Optimizer (Vesper-style queue + restore)
    ├── map_scanner.lua          # Fitur Map Scanner (non-blocking Workspace scan + dialog konfirmasi)
    └── tns_dump.lua             # Fitur Dump Map (Kapurid/TNS_DUMP saveinstance.luau + dialog progress)
```

## Cara Menambah Script Baru

1. Buat file baru di dalam folder `scripts/`, misalnya `scripts/contoh_fitur.lua`.
2. Daftarkan script tersebut di `scripts/registry.lua`:

```lua
{
	name = "Nama Fitur",
	description = "Deskripsi singkat fitur",
	category = "Kategori",
	enabled = true,
	onRun = function()
		-- jalankan fitur di sini
	end,
}
```

## Cara Pakai di Solara / Executor

Jalankan 1 baris ini di Solara:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/Kapurid/TNS_Scrip_Roblox/main/loader.lua"))()
```

File `loader.lua` akan otomatis mengambil semua modul dari folder `hud/` dan `scripts/` di GitHub tanpa perlu menggabungkan file secara manual.

## Pemisahan HUD vs Script

- **`hud/`** → Khusus tampilan, layout, animasi, navigasi, dan update data live ke layar.
- **`scripts/`** → Khusus logika fitur (scanner, dump map, dan fitur tambahan ke depannya).
- **`init.lua`** → Penghubung yang memuat `hud/` dan `scripts/` lalu menjalankannya.
