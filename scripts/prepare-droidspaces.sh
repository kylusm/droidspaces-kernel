#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
KERNEL_DIR="${ROOT_DIR}/kernel-5.10"
PATCH_DIR="${ROOT_DIR}/patches"
DEFCONFIG="${KERNEL_DIR}/arch/arm64/configs/gki_defconfig"
DROIDSPACES_BASE="https://raw.githubusercontent.com/ravindu644/Droidspaces-OSS/main/Documentation/resources/kernel-patches/GKI/below-kernel-6.12"

[[ -d "${KERNEL_DIR}/.git" ]] || { echo "Kernel source missing: ${KERNEL_DIR}" >&2; exit 1; }
[[ -f "${DEFCONFIG}" ]] || { echo "GKI defconfig missing: ${DEFCONFIG}" >&2; exit 1; }
[[ -f "${PATCH_DIR}/001-sysvipc-oemdata.patch" ]] || {
  echo "SysV IPC OEM-data compatibility patch is missing" >&2
  exit 1
}

mkdir -p "${PATCH_DIR}"

curl -fL --retry 3 "${DROIDSPACES_BASE}/002.5.10_or_lower_use_android_abi_padding_for_posix_mqueue.patch" \
  -o "${PATCH_DIR}/002-posix-mqueue-kabi.patch"

cd "${KERNEL_DIR}"
echo "Applying SysV IPC OEM-data and POSIX mqueue ABI patches"
for patch_file in \
  "${PATCH_DIR}/001-sysvipc-oemdata.patch" \
  "${PATCH_DIR}/002-posix-mqueue-kabi.patch"; do
  echo "Checking $(basename "${patch_file}")"
  git apply --stat "${patch_file}"
  git apply --check "${patch_file}"
  git apply "${patch_file}"
done

git diff --check

# SysV IPC task state is stored in OEM-data slots 1-3. Keep the original
# sysvsem/sysvshm members in place as ABI padding so prebuilt ROM modules
# retain their task_struct offsets. OEM slot 0 and KABI reserved4-8 remain
# owned by the Oplus sched-assist and rootguard modules respectively.
TASK_STRUCT="${KERNEL_DIR}/include/linux/sched.h"
grep -Eq '^[[:space:]]*struct sysv_sem[[:space:]]+sysvsem;' "${TASK_STRUCT}" || {
  echo "ABI check failed: original task_struct sysvsem slot was removed" >&2
  exit 1
}
grep -Eq '^[[:space:]]*struct sysv_shm[[:space:]]+sysvshm;' "${TASK_STRUCT}" || {
  echo "ABI check failed: original task_struct sysvshm slot was removed" >&2
  exit 1
}
grep -Fq 'return (struct sysv_sem *)&task->android_oem_data1[1];' "${TASK_STRUCT}" || {
  echo "ABI check failed: SysV semaphore state is not mapped to OEM data slot 1" >&2
  exit 1
}
grep -Fq 'return (struct sysv_shm *)&task->android_oem_data1[2];' "${TASK_STRUCT}" || {
  echo "ABI check failed: SysV shared-memory state is not mapped to OEM data slots 2-3" >&2
  exit 1
}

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
