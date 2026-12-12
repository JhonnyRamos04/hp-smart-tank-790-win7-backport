#!/usr/bin/env bash
set -euo pipefail

# Builds the clean Windows 7 (v3) driver package for the HP Smart Tank 790
# directly from HP's official HPEasyStart Webpack installer (.exe).
#
# Usage:
#   ./scripts/build_package.sh <path-to-HPEasyStart-ST790-Webpack.exe> [output-dir]

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
INSTALLER_BAT="${SCRIPT_DIR}/install_st790_win7.bat"

if [[ $# -lt 1 ]]; then
    echo "Usage: $0 <path-to-HPEasyStart-ST790-Webpack.exe> [output-dir]" >&2
    exit 1
fi

WEBPACK_EXE="$1"
OUTPUT_BASE="${2:-${REPO_ROOT}/dist}"
PKG_NAME="ST790-Win7-Print-v3"
PKG_DIR="${OUTPUT_BASE}/${PKG_NAME}"
ZIP_PATH="${OUTPUT_BASE}/${PKG_NAME}.zip"

if [[ ! -f "${WEBPACK_EXE}" ]]; then
    echo "[ERROR] File not found: ${WEBPACK_EXE}" >&2
    exit 1
fi

if [[ ! -f "${INSTALLER_BAT}" ]]; then
    echo "[ERROR] Missing installer script: ${INSTALLER_BAT}" >&2
    exit 1
fi

if ! command -v 7z >/dev/null 2>&1; then
    echo "[ERROR] 7-Zip (7z) is required. Install p7zip / 7zip and try again." >&2
    exit 1
fi

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "${TMP_DIR}"' EXIT

echo "[1/4] Verifying archive contents..."
ARCHIVE_LIST="$(7z l -t7z "${WEBPACK_EXE}" 2>/dev/null || true)"
if ! grep -q "Driver/hpygid35\.inf" <<< "${ARCHIVE_LIST}"; then
    echo "[ERROR] This executable does not contain Driver/hpygid35.inf." >&2
    echo "Make sure you downloaded the full HPEasyStart ST790 Webpack (e.g. HPEasyStart-17.6.9-ST790_55_5_5133_1_Webpack.exe), not the PSA-only package." >&2
    exit 1
fi

echo "[2/4] Extracting signed v3 driver files from HP Webpack..."
7z x -t7z -y -o"${TMP_DIR}" "${WEBPACK_EXE}" \
    Driver/hpygid35.inf \
    Driver/hpygid35.cat \
    Driver/hpygid35.ini \
    Driver/hpygid35-pipelineconfig.xml \
    Driver/hpygidDataMap.xml \
    Driver/hpygidMN35.gpd \
    Driver/hpst_790.gpd \
    Driver/hpst_790_features.gpd \
    Driver/LOCALE.GPD \
    Driver/MSXPSINC.GPD \
    Driver/STDDTYPE.GDL \
    Driver/STDNAMES.GPD \
    Driver/STDSCHEM.GDL \
    Driver/STDSCHMX.GDL \
    Driver/HPRestStub.INF \
    Driver/HPRestStub.CAT \
    Driver/HPeSCLScan.INF \
    Driver/hpesclscan.CAT \
    Driver/HPScanDrvConfig.XML \
    Driver/drivers/scanner \
    Driver/amd64/hpbxpsrender_x64.cab \
    Driver/amd64/hpgidudmio_x64.cab \
    Driver/amd64/hpfime53.dll \
    Driver/amd64/hpUIMDDialog35.dll \
    Driver/amd64/hpygiddrv35.dll \
    Driver/amd64/hpygidres35.dll \
    Driver/amd64/hpygidUI35.dll \
    Driver/amd64/hpinkcoi3854.dll \
    Driver/amd64/hpinkins3854.exe \
    Driver/amd64/hpinksts3854.dll \
    Driver/amd64/hpinksts3854LM.dll \
    Driver/amd64/mxdwdrv.dll \
    Driver/amd64/xpssvcs.dll \
    Driver/amd64/UNIDRV.DLL \
    Driver/amd64/UNIDRV.HLP \
    Driver/amd64/UNIDRVUI.DLL \
    Driver/amd64/UNIRES.DLL \
    Driver/i386/hpbxpsrender_x86.cab \
    Driver/i386/hpgidudmio_x86.cab \
    Driver/i386/hpfime53.dll \
    Driver/i386/hpUIMDDialog35.dll \
    Driver/i386/hpygiddrv35.dll \
    Driver/i386/hpygidres35.dll \
    Driver/i386/hpygidUI35.dll \
    Driver/i386/hpinkcoi3854.dll \
    Driver/i386/hpinkins3854.exe \
    Driver/i386/hpinksts3854.dll \
    Driver/i386/hpinksts3854LM.dll \
    Driver/i386/mxdwdrv.dll \
    Driver/i386/xpssvcs.dll \
    Driver/i386/UNIDRV.DLL \
    Driver/i386/UNIDRV.HLP \
    Driver/i386/UNIDRVUI.DLL \
    Driver/i386/UNIRES.DLL >/dev/null

echo "[3/4] Assembling ${PKG_DIR}..."
rm -rf "${PKG_DIR}"
mkdir -p "${PKG_DIR}"
cp -R "${TMP_DIR}/Driver/." "${PKG_DIR}/"
cp "${INSTALLER_BAT}" "${PKG_DIR}/install_st790_win7.bat"

echo "[4/4] Creating portable archive..."
rm -f "${ZIP_PATH}"
if command -v zip >/dev/null 2>&1; then
    (cd "${OUTPUT_BASE}" && zip -qr "${PKG_NAME}.zip" "${PKG_NAME}")
else
    (cd "${OUTPUT_BASE}" && 7z a -tzip -bso0 -bsp0 "${PKG_NAME}.zip" "${PKG_NAME}")
fi

echo ""
echo "[OK] Package built successfully:"
echo "  Folder : ${PKG_DIR}"
echo "  Archive: ${ZIP_PATH}"
echo "Copy the folder or ZIP to your Windows 7 machine and run install_st790_win7.bat as Administrator."
