# Technical Notes: How the Windows 7 Backport Works

This document explains why modern HP Smart Tank 790 installers fail on Windows 7 and why the extracted v3 driver package works cleanly without modifying any signed binary.

## 1. The Problem

Modern HP Smart Tank 790 software packages fail on Windows 7 for three separate reasons:

| Failure Point | Root Cause |
| --- | --- |
| **HP EasyStart GUI** | Blocks Windows 7 at startup and requires modern runtime prerequisites (WebView2 / .NET / UWP Print Support Apps). |
| **v4 Print Driver (`hpygid35_V4.inf`)** | Windows 7 (NT 6.1) does not support the Type 4 (v4) printer driver model introduced in Windows 8. |
| **Windows 10/11 Shared Printer (Point-and-Print)** | Sharing a v4 printer from Windows 10/11 to a Windows 7 client triggers driver mismatch / `0x0000011b` / Point-and-Print failures. |

## 2. The Discovery

Inspecting `HPEasyStart-17.6.9-ST790_55_5_5133_1_Webpack.exe` (a standard `7zS.sfx` 7-Zip self-extracting archive) reveals that HP still bundles a complete, digitally signed **Type 3 (v3) PCL3 driver** under `Driver/`:

- **INF:** `Driver/hpygid35.inf`
- **Catalog Signature:** `Driver/hpygid35.cat` (`DriverVer=04/02/2025,35.01.2004.9700`)
- **Explicit OS Targets in `[Manufacturer]`:**
  - `NTx86.6.1` (Windows 7 32-bit)
  - `NTamd64.6.1` (Windows 7 64-bit)
  - `NTx86.6.2` / `NTamd64.6.2` (Windows 8)
  - `NTx86.6.3` / `NTamd64.6.3` (Windows 8.1)

Because `hpygid35.inf` and its referenced files are extracted **verbatim** without editing a single byte, HP's original catalog signature (`hpygid35.cat`) remains completely valid.

## 3. Why `build_package` Filters Specific Files

The raw `Driver/` directory inside HP's Webpack mixes v3 files, v4 files (`hpgid35v4*`, `hpbxpsv435.dll`), language metadata, fonts, and setup executables.

`scripts/build_package.sh` and `scripts/build_package.ps1` extract only the files referenced by `hpygid35.inf` (and its `CopyINF` dependencies `HPRestStub.inf` and `HPeSCLScan.inf`):

- Core GPD/GDL/XML definitions (`hpst_790.gpd`, `hpst_790_features.gpd`, `hpygid35-pipelineconfig.xml`, etc.)
- `amd64/` and `i386/` v3 Unidrv/XPS rendering binaries and CABs
- `drivers/scanner/` WIA/eSCL scanner DLLs

This reduces a **493 MB** installer to a **~28 MB** self-contained package.

## 4. How `install_st790_win7.bat` Installs Without Errors

1. **Driver Store Staging:** Runs `pnputil -i -a hpygid35.inf` to import the signed package into the Windows Driver Store.
2. **Driver Registration:** Runs `rundll32 printui.dll,PrintUIEntry /ia /m "HP Smart Tank 790 series PCL3 (V3)" /f hpygid35.inf`.
3. **Queue Creation:**
   - **IP Mode:** Dynamically finds `prnport.vbs` across any Windows 7 locale under `%SystemRoot%\System32\Printing_Admin_Scripts\`, creates a Standard TCP/IP Raw Port 9100, and binds the v3 driver.
   - **UNC Share Mode:** Registers `\\HOST\Share` directly under `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Ports`, restarts the Print Spooler, and binds the local v3 driver to that Local Port. This completely bypasses remote v4 driver negotiation with Windows 10/11 hosts.

## 5. SHA-256 Signature Requirement on Windows 7

Because the driver catalog is signed in 2025 with SHA-256, Windows 7 SP1 systems that have never received **KB4474419** will fail signature verification during `PrintUIEntry`. Installing KB4474419 resolves the issue immediately without needing Test Signing mode.
