#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
KERNEL_DIR="${ROOT_DIR}/kernel-5.10"
PATCH_DIR="${ROOT_DIR}/patches"
DEFCONFIG="${KERNEL_DIR}/arch/arm64/configs/gki_defconfig"
DROIDSPACES_PATCH_REV="7a4822dc5996bec1d01eb2627960c41b1ed482a1"
DROIDSPACES_PATCH_SOURCE="https://github.com/ravindu644/Droidspaces-OSS/blob/${DROIDSPACES_PATCH_REV}/Documentation/resources/kernel-patches/GKI/below-kernel-6.12/002.5.10_or_lower_use_android_abi_padding_for_posix_mqueue.patch"

[[ -d "${KERNEL_DIR}/.git" ]] || { echo "Kernel source missing: ${KERNEL_DIR}" >&2; exit 1; }
[[ -f "${DEFCONFIG}" ]] || { echo "GKI defconfig missing: ${DEFCONFIG}" >&2; exit 1; }
[[ -f "${PATCH_DIR}/001-sysvipc-oemdata.patch" ]] || {
  echo "SysV IPC OEM-data compatibility patch is missing" >&2
  exit 1
}

mkdir -p "${PATCH_DIR}"

[[ -s "${PATCH_DIR}/002-posix-mqueue-kabi.patch" ]] || {
  echo "Pinned POSIX mqueue ABI patch is missing from the repository" >&2
  exit 1
}

cd "${KERNEL_DIR}"
echo "Applying SysV IPC OEM-data and POSIX mqueue ABI patches (POSIX patch source: ${DROIDSPACES_PATCH_SOURCE})"
for patch_file in \
  "${PATCH_DIR}/001-sysvipc-oemdata.patch" \
  "${PATCH_DIR}/002-posix-mqueue-kabi.patch"; do
  echo "Checking $(basename "${patch_file}")"
  git apply --check "${patch_file}"
  git apply "${patch_file}"
done

git diff --check

# The POSIX mqueue patch is pinned to an immutable Droidspaces source commit.
# Verify the exact Git blob so an upstream change cannot silently alter ABI code.
MQ_PATCH="${PATCH_DIR}/002-posix-mqueue-kabi.patch"
MQ_PATCH_BLOB="$(git hash-object "${MQ_PATCH}")"
if [ "${MQ_PATCH_BLOB}" != "880bf138f42ed3931ddab5c8aa6eaf9d7e2e2cc1" ]; then
  echo "ABI check failed: pinned POSIX mqueue patch content changed" >&2
  exit 1
fi

# Keep the ROM's original task_struct layout: CONFIG_SYSVIPC must not insert
# sysvsem/sysvshm members. Store their live state in OEM-data slots 1-3.
TASK_STRUCT="${KERNEL_DIR}/include/linux/sched.h"
USER_STRUCT="${KERNEL_DIR}/include/linux/sched/user.h"
if grep -Eq 'struct sysv_sem[[:space:]]+sysvsem;|struct sysv_shm[[:space:]]+sysvshm;' "${TASK_STRUCT}"; then
  echo "ABI check failed: SysV IPC members must not be embedded in task_struct" >&2
  exit 1
fi
grep -Fq 'ANDROID_OEM_DATA_ARRAY(1, 32);' "${TASK_STRUCT}" || {
  echo "ABI check failed: expected 32-slot Android OEM task data padding is unavailable" >&2
  exit 1
}
for slot in 4 5 6 7 8; do
  grep -Fq "ANDROID_KABI_RESERVE(${slot});" "${TASK_STRUCT}" || {
    echo "ABI check failed: task_struct Android KABI reserve ${slot} is missing" >&2
    exit 1
  }
done
grep -Fq 'return (struct sysv_sem *)&task->android_oem_data1[1];' "${TASK_STRUCT}" || {
  echo "ABI check failed: sysvsem is not mapped to OEM-data slot 1" >&2
  exit 1
}
grep -Fq 'return (struct sysv_shm *)&task->android_oem_data1[2];' "${TASK_STRUCT}" || {
  echo "ABI check failed: sysvshm is not mapped to OEM-data slots 2-3" >&2
  exit 1
}
grep -Fq 'ANDROID_KABI_USE(1, unsigned long mq_bytes);' "${USER_STRUCT}" || {
  echo "ABI check failed: POSIX mqueue accounting is not mapped to user_struct KABI slot 1" >&2
  exit 1
}

# SysV IPC task state is stored in OEM-data slots 1-3; slot 0 and the
# Android KABI reserve slots remain available to the ROM's Oplus modules.
# This target depends on the OEM-data array being present in task_struct.
./scripts/config --file "${DEFCONFIG}" \
  --enable SYSVIPC \
  --enable ANDROID_VENDOR_OEM_DATA \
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
grep -E '^(CONFIG_(SYSVIPC|ANDROID_VENDOR_OEM_DATA|POSIX_MQUEUE|IPC_NS|PID_NS|DEVTMPFS|NETFILTER_XT_MATCH_ADDRTYPE|USER_NS|IP6_NF_NAT|IP6_NF_TARGET_MASQUERADE|MACVLAN)=|# CONFIG_(CFS_BANDWIDTH|CGROUP_PIDS) is not set)' "${DEFCONFIG}" || true
