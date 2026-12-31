# Droidspaces kernel build

Automated GitHub Actions build for the Oplus MT6895 kernel.

## Source revisions

- Manifest: [oplus-mt6895/kernel_manifest](https://github.com/oplus-mt6895/kernel_manifest), branch `cpa`
- Kernel: `oplus-mt6895/android_kernel_oplus_mt6895`, branch `lineage-24.0`
- Kernel modules: `oplus-mt6895/android_kernel_modules_oplus_mt6895`, branch `lineage-24.0`

## Droidspaces configuration

The workflow builds the kernel image and MT6895 DTB only. It skips both in-tree and out-of-tree module build/install targets; existing module-related config values are otherwise left unchanged. The workflow applies an MT6895-specific SYSVIPC KABI fix and the Linux 5.10 POSIX message-queue ABI patch, then enables the Droidspaces GKI-supported options in `kernel-5.10/arch/arm64/configs/gki_defconfig`.

The MT6895 SYSVIPC fix places the per-task semaphore/shared-memory state in unused `sched_entity` KABI slots 1–3. It deliberately preserves `task_struct` KABI slots 4–8, which are used by Oplus secureguard, and leaves Oplus scheduler vendor data intact.

Enabled: SYSVIPC, POSIX message queues, PID/IPC namespaces, devtmpfs, addrtype match, user namespaces, IPv6 NAT, macvlan, and tmpfs ACL/xattrs.\n\nThe workflow also enables built-in nftables support for inet, netdev, and ARP families, with conntrack, NAT/masquerade, reject, logging, limit, queue, quota, hash, socket, TPROXY, and compatibility expressions. The final generated `.config` is checked to ensure these options remain enabled.

Intentionally not enabled:
- Owner-mapped bind mounts: not supported by this 5.10 kernel.
- CPU and process limits (`CONFIG_CFS_BANDWIDTH`, `CONFIG_CGROUP_PIDS`): the Droidspaces GKI guide warns these break the vendor-module ABI unless every kernel module is rebuilt and flashed together.

## Build

The workflow is started manually from the Actions tab; pushes do not trigger builds. The `droidspaces-mt6895-kernel` artifact contains `Image.gz`, `mt6895.dtb`, the build log, and the synced manifest. The resulting kernel image is intended to replace only the kernel payload in the separately held original `boot-Run13.img`; its ramdisk and boot metadata are retained when repacking locally. The original boot image is kept outside this public repository.
