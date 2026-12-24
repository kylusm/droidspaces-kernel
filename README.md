# Droidspaces kernel build

Automated GitHub Actions build for the Oplus MT6895 kernel.

## Source revisions

- Manifest: [oplus-mt6895/kernel_manifest](https://github.com/oplus-mt6895/kernel_manifest), branch `cpa`
- Kernel: `oplus-mt6895/android_kernel_oplus_mt6895`, branch `lineage-24.0`
- Kernel modules: `oplus-mt6895/android_kernel_modules_oplus_mt6895`, branch `lineage-24.0`

## Droidspaces configuration

The workflow applies the GKI ABI patches required for Linux 5.10, then enables the Droidspaces GKI-supported options in `kernel-5.10/arch/arm64/configs/gki_defconfig`.

Enabled: SYSVIPC, POSIX message queues, PID/IPC namespaces, devtmpfs, addrtype match, user namespaces, IPv6 NAT, macvlan, and tmpfs ACL/xattrs.

Intentionally not enabled:
- Owner-mapped bind mounts: not supported by this 5.10 kernel.
- CPU and process limits (`CONFIG_CFS_BANDWIDTH`, `CONFIG_CGROUP_PIDS`): the Droidspaces GKI guide warns these break the vendor-module ABI unless every kernel module is rebuilt and flashed together.

## Build

A push to `main` or a manual run from the Actions tab starts the build. The `droidspaces-mt6895-kernel` artifact contains the available kernel image, DTBs, modules, build log, and synced manifest.
