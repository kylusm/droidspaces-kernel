# Droidspaces kernel build

Automated GitHub Actions build for the Oplus MT6895 kernel.

## Source revisions

- Manifest: [oplus-mt6895/kernel_manifest](https://github.com/oplus-mt6895/kernel_manifest), branch `cpa`
- Kernel: `oplus-mt6895/android_kernel_oplus_mt6895`, branch `lineage-24.0`
- Kernel modules: `oplus-mt6895/android_kernel_modules_oplus_mt6895`, branch `lineage-24.0`

## Droidspaces configuration

The workflow applies an MT6895-specific SYSVIPC KABI fix and the Linux 5.10 POSIX message-queue ABI patch, then enables the Droidspaces GKI-supported options in `kernel-5.10/arch/arm64/configs/gki_defconfig`.

The MT6895 SYSVIPC fix places the per-task semaphore/shared-memory state in unused `sched_entity` KABI slots 1–3. It deliberately preserves `task_struct` KABI slots 4–8, which are used by Oplus secureguard, and leaves Oplus scheduler vendor data intact.

Enabled: SYSVIPC, POSIX message queues, PID/IPC namespaces, devtmpfs, addrtype match, user namespaces, IPv6 NAT, macvlan, and tmpfs ACL/xattrs.

Intentionally not enabled:
- Owner-mapped bind mounts: not supported by this 5.10 kernel.
- CPU and process limits (`CONFIG_CFS_BANDWIDTH`, `CONFIG_CGROUP_PIDS`): the Droidspaces GKI guide warns these break the vendor-module ABI unless every kernel module is rebuilt and flashed together.

## Build

The workflow is started manually from the Actions tab; pushes do not trigger builds. It reuses the device build configuration but overrides the make targets to compile only `Image.gz` and `mediatek/mt6895.dtb`. Kernel modules and external vendor modules are not built or installed. The `droidspaces-mt6895-kernel` artifact contains `Image.gz`, `mt6895.dtb`, the build log, and the synced manifest. AnyKernel3 packaging is a separate step and must be configured for the target device's actual boot/vendor_boot layout; the original boot image is not stored in this repository.


## nftables

The build workflow enables the Linux 5.10 nftables core (`NF_TABLES`), mixed IPv4/IPv6 `inet` tables, `netdev` tables, NAT, conntrack expressions, counters, limits, logging, masquerade, redirect, queue, reject, compatibility, socket, TPROXY, and common set/object expressions. These options are built into the kernel (`=y`) so the feature does not depend on separately packaging nftables kernel modules.

The workflow verifies the resolved `.config` after Kconfig processing. The Android userspace still needs an `nft` binary compatible with the kernel's nf_tables netlink API.
