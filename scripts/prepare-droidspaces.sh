#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
KERNEL_DIR="${ROOT_DIR}/kernel-5.10"
PATCH_DIR="${ROOT_DIR}/patches"
DEFCONFIG="${KERNEL_DIR}/arch/arm64/configs/gki_defconfig"
DROIDSPACES_BASE="https://raw.githubusercontent.com/ravindu644/Droidspaces-OSS/main/Documentation/resources/kernel-patches/GKI/below-kernel-6.12"

[[ -d "${KERNEL_DIR}/.git" ]] || { echo "Kernel source missing: ${KERNEL_DIR}" >&2; exit 1; }
[[ -f "${DEFCONFIG}" ]] || { echo "GKI defconfig missing: ${DEFCONFIG}" >&2; exit 1; }

mkdir -p "${PATCH_DIR}"

curl -fL --retry 3 "${DROIDSPACES_BASE}/001.GKI-below-6.12-fix_sysvipc_kabi_6_7_8.patch" \
  -o "${PATCH_DIR}/001-sysvipc-kabi.patch"
curl -fL --retry 3 "${DROIDSPACES_BASE}/002.5.10_or_lower_use_android_abi_padding_for_posix_mqueue.patch" \
  -o "${PATCH_DIR}/002-posix-mqueue-kabi.patch"

cd "${KERNEL_DIR}"
for patch_file in \
  "${PATCH_DIR}/001-sysvipc-kabi.patch" \
  "${PATCH_DIR}/002-posix-mqueue-kabi.patch"; do
  echo "Checking $(basename "${patch_file}")"
  git apply --check "${patch_file}"
  git apply "${patch_file}"
done

# Droidspaces' GKI guide requires editing gki_defconfig itself, not merging
# the non-GKI option list as a generic fragment.
./scripts/config --file "${DEFCONFIG}" \
  --enable SYSVIPC \
  --enable POSIX_MQUEUE \
  --enable IPC_NS \
  --enable PID_NS \
  --enable DEVTMPFS \
  --enable NETFILTER_XT_MATCH_ADDRTYPE \
  --enable USER_NS \
  --enable IP6_NF_NAT \
  --enable IP6_NF_TARGET_MASQUERADE \
  --enable MACVLAN

echo "Droidspaces GKI settings staged in ${DEFCONFIG}"
grep -E '^(CONFIG_(SYSVIPC|POSIX_MQUEUE|IPC_NS|PID_NS|DEVTMPFS|NETFILTER_XT_MATCH_ADDRTYPE|USER_NS|IP6_NF_NAT|IP6_NF_TARGET_MASQUERADE|MACVLAN)=|# CONFIG_(CFS_BANDWIDTH|CGROUP_PIDS) is not set)' "${DEFCONFIG}" || true
