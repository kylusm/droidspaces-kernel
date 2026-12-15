# Droidspaces Kernel Build

GitHub Actions build workspace for the MT6895 Android 12 / Linux 5.10.260 kernel with Droidspaces GKI support.

## Sources

- Kernel: [V1NAY007/android_kernel_oplus_mt6895](https://github.com/V1NAY007/android_kernel_oplus_mt6895), pinned to the immutable commit recorded in [`sources.lock`](sources.lock).
- External modules: [V1NAY007/android_kernel_modules_oplus_mt6895](https://github.com/V1NAY007/android_kernel_modules_oplus_mt6895), also pinned in [`sources.lock`](sources.lock).
- Droidspaces configuration and ABI patches: [Droidspaces-OSS](https://github.com/ravindu644/Droidspaces-OSS).

The upstream source repositories are fetched by CI at the exact commits in `sources.lock`; builds no longer follow a moving branch head. The full upstream kernel source is about 2.2 GB, so this repository stores immutable source pins and the project-owned ABI patches instead of duplicating the upstream history. Both Droidspaces ABI patches are checked in under `patches/`.

## Build

Open **Actions → Build MT6895 kernel → Run workflow**. The workflow prepares the Android 12 5.10 build environment, applies the two required GKI ABI patches, enables the Droidspaces options in `gki_defconfig`, and invokes the source tree's `build.config.oplus6895`.

The workflow uploads the generated distribution directory as a GitHub Actions artifact.

## Droidspaces options

Enabled, subject to Kconfig dependencies:

- PID and IPC namespaces
- SYSVIPC and POSIX message queues
- devtmpfs
- User namespaces
- Macvlan
- IPv6 NAT and MASQUERADE

CPU bandwidth and cgroup PID limits remain disabled to preserve the stock vendor-module ABI.

## Important

The first CI deliverable is the kernel distribution (kernel image, MT6895 DTB and built modules). A flashable `boot.img` is not generated until the matching device boot image/header and packaging inputs are available and verified. Do not flash an artifact until it has been tested on the exact device.
