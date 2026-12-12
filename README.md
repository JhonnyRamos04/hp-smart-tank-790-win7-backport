# HP Smart Tank 790 — Windows 7 (v3) Driver Backport

Install the **HP Smart Tank 790** on **Windows 7 (32-bit and 64-bit)** using HP's own digitally signed v3 PCL3 driver — without HP EasyStart bloatware and without Windows 10/11 v4 Point-and-Print errors.

> **Why this works:** Even though HP EasyStart drops Windows 7 support in its modern installer UI, the official HP Smart Tank 790 Webpack (`HPEasyStart-17.6.9-ST790_55_5_5133_1_Webpack.exe`) still ships an intact, HP-signed **v3 print driver** (`hpygid35.inf`, targeting `NTx86.6.1` and `NTamd64.6.1`). These scripts extract only that signed ~28 MB driver package from the ~493 MB installer and register it cleanly on Windows 7.

---

## Quick Start

### 1. Download the official HP installer

Download the full **HP EasyStart ST790 Webpack** from HP's official support page (look for the full driver package such as `HPEasyStart-17.6.9-ST790_55_5_5133_1_Webpack.exe`, ~493 MB).

> **Note:** Newer PSA-only packages (which only contain `PSA/`, `HPEasyStart/`, `Fax/`, and `Scan/`) do **not** include `Driver/hpygid35.inf`. The builder script checks for this automatically and warns you if you grabbed the wrong file.

### 2. Build the portable Windows 7 driver package

You need **7-Zip** (`7z`) installed on the machine where you build the package.

**On Linux / macOS:**

```bash
./scripts/build_package.sh /path/to/HPEasyStart-17.6.9-ST790_55_5_5133_1_Webpack.exe
```

**On Windows (PowerShell):**

```powershell
.\scripts\build_package.ps1 -WebpackExe .\HPEasyStart-17.6.9-ST790_55_5_5133_1_Webpack.exe
```

This creates:
- `dist/ST790-Win7-Print-v3/` — ready-to-run folder containing the signed v3 driver + `install_st790_win7.bat`
- `dist/ST790-Win7-Print-v3.zip` — portable ~28 MB archive you can copy via USB to any Windows 7 PC

### 3. Install on Windows 7

1. Copy `ST790-Win7-Print-v3` (or unzip `ST790-Win7-Print-v3.zip`) onto your Windows 7 PC.
2. Right-click **`install_st790_win7.bat`** and choose **Run as administrator**.
3. Pick your connection mode when prompted:

| Option | Mode | Best For |
| --- | --- | --- |
| `1` | **Network IP (TCP/IP Port 9100)** | Printer connected to Wi-Fi or Ethernet with a static/reserved IP |
| `2` | **Shared Printer (`\\HOST\Share`)** | Printer shared from a Windows 10/11 PC (uses a Local Port to bypass v4 Point-and-Print errors) |
| `3` | **Driver Only** | Staging the signed v3 driver in Windows 7 so you can add a USB or manual queue later |

---

## How It Works

```mermaid
flowchart LR
    A["Official HP Webpack (.exe, ~493 MB)"] --> B["build_package.sh / .ps1"]
    B --> C["ST790-Win7-Print-v3 (~28 MB)<br/>Original HP signature intact"]
    C --> D["install_st790_win7.bat (Win7 Admin)"]
    D --> E["pnputil + PrintUIEntry<br/>Registers HP Smart Tank 790 PCL3 (V3)"]
```

For the full technical breakdown (why v4 breaks on Windows 7, INF architecture, and Local Port UNC binding), see [docs/HOW_IT_WORKS.md](docs/HOW_IT_WORKS.md).

---

## Requirements & Troubleshooting

- [ ] **Administrator privileges** — `install_st790_win7.bat` must be run as Administrator (`pnputil`, registry port registration, and spooler restart require elevation).
- [ ] **Windows 7 SHA-256 support (`KB4474419`)** — Because HP signed `hpygid35.cat` with SHA-256, an unpatched Windows 7 SP1 may reject the driver signature. Install Microsoft update **KB4474419** (SHA-2 code signing support for Windows 7) first.
- [ ] **Locale-independent port creation** — Option `1` automatically locates `prnport.vbs` regardless of Windows 7 UI language (`en-US`, `es-ES`, etc.).
- [ ] **Shared printer credentials** — For Option `2`, verify you can reach `\\HOST\Share` from Windows Explorer first so Windows 7 has cached network credentials if the host requires authentication.

---

## Repository Layout

```text
.
├── scripts/
│   ├── build_package.sh       # Extracts signed v3 driver from HP Webpack (Linux/macOS)
│   ├── build_package.ps1      # Extracts signed v3 driver from HP Webpack (Windows)
│   └── install_st790_win7.bat # Interactive Windows 7 driver & queue installer
├── docs/
│   └── HOW_IT_WORKS.md        # Technical analysis and backport notes
├── LICENSE                    # MIT License (scripts & documentation only)
└── README.md
```

---

## Why HP Binaries Are Not Included

This repository intentionally contains **only open-source scripts and documentation**:

1. **Copyright & Licensing:** HP's driver binaries (`.exe`, `.dll`, `.cat`, `.inf`, `.gpd`) are proprietary software owned by HP Inc. and cannot be redistributed under the MIT License.
2. **Trust & Security:** Extracting the driver directly from HP's official installer guarantees you get untouched, HP-signed binaries (`hpygid35.cat` stays valid) rather than trusting third-party re-uploads.
3. **Repository Size:** HP's official webpack is ~493 MB, well above GitHub's 100 MB file limit.

## Disclaimer & License

- All scripts and documentation in this repository are licensed under the [MIT License](LICENSE).
- **HP** and **HP Smart Tank** are registered trademarks of HP Inc. This project is an independent community tool and is not affiliated with, endorsed by, or supported by HP Inc.
- Use at your own risk. Always download the base installer directly from HP's official website.
