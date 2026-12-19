# KernelSU component upgrade attempt and rollback

Fork: `itselinachan/time-my-galaxy`, base `MocLG/Time-My-Galaxy` `main` at
`2683b96cf889e2b2d6e6d974ede16a830cd99d89`.

## Outcome

The stock upstream tiann/KernelSU **v3.3.2 LKM is not safe on these Samsung
devices** and is not shipped. Running the stock v3.3.2 legacy provider from the
initial fork build (`deb806470`, preserved on branch `attempt/ksu-v3.3.2`)
hard-locks the whole phone when **Root / Start exploit** is tapped. Release
**v1.7.9** keeps the default on the proven Samsung-patched v3.2.5 helpers and
adds an opt-in, experimental Samsung-patched v3.3.2 KDP provider; it never uses
the stock v3.3.2 LKM. **v1.7.10** keeps that provider opt-in and adds helper
late-load diagnostics plus a 120 s wait for slow synchronous late-load stages;
the default remains v3.2.5.

Cause: the fork's original legacy helpers were Samsung-patched KernelSU builds
(6.1 helpers are v3.2.5 with a custom `--ephemeral` flag that skips
`/data/adb` staging under DEFEX and carries Samsung KDP/RKP/DEFEX and Exynos
no-patch-text handling). Upstream v3.3.2 ships one stock LKM per KMI with none
of that handling, and its `late-load` unconditionally runs `utils::install()`
(no `--ephemeral`). The stock module's live text patching is rejected by
Samsung EL2/KDP and the device freezes. See the Samsung port notes in
`newazbenalam/Root-My-Galaxy-Payloads` (`kernelsu/README.md`) and
`KernelSU-Next/KernelSU-Next` commit `b8dafae` ("feat: add Samsung
KDP/RKP/DEFEX late-load compatibility").

Release **v1.7.6** restored the default legacy provider and all
`payloads/ksud-*` helpers to the original Samsung-patched v3.2.5 builds
(`tiann/KernelSU` manager v3.2.5 pin, `me.weishu.kernelsu`, versionCode 32525,
UAPI 2). KernelSU-Next 3.4.2 (`com.rifsxd.ksunext`) and the DirtyFrag/Samsung
fallback are unchanged. The stock v3.3.2 LKM remains blocked; the opt-in
`ksud-332` helper uses a separately patched Samsung v3.3.2 source instead.

## Experimental KernelSU v3.3.1 KDP provider (opt-in, v1.7.7)

Release **v1.7.7** adds an opt-in `kernelsu-331` provider for payloads whose
kernel release is `6.1.162-android14-11` (including all three SM-A376B builds).
The default provider remains the proven Samsung-patched v3.2.5. Switching to
3.3.1 requires an explicit confirmation dialog on Tools, pins the official
KernelSU v3.3.1 manager (versionCode 32680) and stages `ksud-331`. Switching
back to v3.2.5 reinstalls manager 32525 on the next run.

**Not yet device-verified on SM-A376B.** The reference RootMyS24 build was
only device-tested on SM-S9280 / `S9280ZHS6EZJ1`. The LKM was compiled from
official tiann v3.3.1 (`0c0fdb960178fa12d80d6cbcfdcb6ad8be6a865d`) with Samsung
KDP (`CONFIG_KSU_SAMSUNG_KDP=y`), RKP (`CONFIG_KSU_SAMSUNG_RKP=y`), DEFEX
(`CONFIG_KSU_SAMSUNG_DEFEX=y`), no-patch-text
(`CONFIG_KSU_SAMSUNG_NO_PATCH_TEXT=y`) and the module-effective soft-reboot
patch. Patches and notices are in `tools/ksu-331/`; CI workflow
`.github/workflows/ksu-331.yml` builds the LKM with DDK
`ghcr.io/ylarod/ddk-min:android14-6.1-20260313`, sets vermagic
`6.1.162-android14-11`, rewrites `module_layout` CRC to the GKI
`android14-6.1` value `0xea759d7f`, strips it and embeds it into `ksud`.

Build verification (workflow run `50091540991`, commit `1baee10`):

| Artifact | Bytes | SHA-256 |
| --- | ---: | --- |
| `tools/ksu-331/patches/0001-samsung-kdp.patch` | 40914 | `ceb2b18445717fd6a8885a087e26c23e61d6e2e90fb7ccb1876848f6b6458980` |
| `tools/ksu-331/patches/0002-soft-reboot-module-effective.patch` | 2950 | `5bb33c55c0ba062db7d27492cbdc8a59ba2770ca22a8df27d3114a0b6d3619a9` |
| built `kernelsu.ko` | 430856 | `aa485225153ef91ddefa7075fee0af56ae5bf71779f3b7aedfda9355393a13db` |
| `payloads/ksud-331-6.1.162-android14-11` | 5150248 | `f1c316357648e4439e3323c62aa6795c30297075fa5bc25115ab21dfb1a3ba3e` |

Checks performed on the built artifacts:

- `kernelsu.ko` `.modinfo` vermagic is exactly
  `6.1.162-android14-11 SMP preempt mod_unload modversions aarch64`;
  `__versions` contains `module_layout` CRC `0xea759d7f`.
- `kernelsu.ko` resolves `prepare_ro_creds`, `kdp_assign_pgd`,
  `kdp_usecount_dec_and_test`, `inc_rlimit_ucounts`, `dec_rlimit_ucounts`,
  `get_task_creds`, `set_task_creds` and has kprobe/kretprobe fallbacks;
  `ksu_patch_text` returns `-EOPNOTSUPP` under no-patch-text.
- The raw-deflate blob at `0x310f6` inside the built `ksud` inflates to exactly
  the built `kernelsu.ko` (same 430856 bytes and SHA-256).
- `ksud` reports `3.3.1 (uapi: 5)`, contains the `--allow-shell` flag and
  `.ksud-stage` late-load path, and does not contain `--ephemeral`.

Official manager pin for this provider (`Provider.KSU331`):

- package `me.weishu.kernelsu`, versionCode `32680`, version `v3.3.1`
- `KernelSU_v3.3.1_32680-release.apk`, 13,637,206 B, sha256
  `b4a059ace71de2fa65cc7f12b1c58d55fc23ab25e057ee4230ce779742abe450`
- URL `https://github.com/tiann/KernelSU/releases/download/v3.3.1/KernelSU_v3.3.1_32680-release.apk`
- late-load args `--allow-shell`

Risk and rollback for v3.3.1: a failed load can panic or freeze the device;
keep Power + Volume Down (~10 s) ready. To return to the proven setup, open the
app, switch **KernelSU 3.3.1 KDP** off (select v3.2.5) and run again so
ManagerPin reinstalls 32525 and stages the v3.2.5 helper. To remove the option
from the repo/payloads entirely, revert the v1.7.7 commit and delete
`payloads/ksud-331-6.1.162-android14-11`, then push a `payloads:` commit (or
revert to backup branch `backup/pre-ksu-331-provider` at `1baee10`).

## Experimental KernelSU v3.3.2 KDP provider (opt-in, v1.7.9)

Release **v1.7.9** adds an opt-in `kernelsu-332` provider for payloads whose
kernel release is `6.1.162-android14-11` (the `A376BXXS6BZJ1`,
`A376BXXS7BZK1` and `A376BXXU5BZI6` SM-A376B builds carry the helper). The
default provider remains the proven Samsung-patched v3.2.5.
Switching to 3.3.2 requires an explicit confirmation dialog on Tools, pins the
official KernelSU v3.3.2 manager (versionCode 32767, UAPI 7) and stages
`ksud-332` with late-load arguments `--ephemeral --allow-shell`. The 3.3.2
helper's `--ephemeral` mode is its own Samsung-safe late-load path: it skips
`/data/adb` staging under DEFEX, stays memory-resident, and `wr_install_daemon`
installs `/data/adb/ksud` after the load through `ksud debug su`. Switching
back to v3.2.5 reinstalls manager 32525 on the next run.

**Not yet device-verified on SM-A376B.** The upstream patch author reports
device testing only on SM-S9180 (`S9180ZHS8FZG1`, Android 16 / kernel
`5.15.189-android13-8-33413713`), not on SM-A376B / Android 14 / 6.1.162.

Source and patches:

- Upstream KernelSU `https://github.com/tiann/KernelSU`, tag `v3.3.2`, commit
  `fdd2012b811825045f757d6dc502707558f140f7` (GPL-3.0).
- `tools/ksu-332/patches/0001-samsung-kdp-rkp-defex.patch`, 38,815 B, SHA-256
  `63913c047a451a2918dc75bf6d1100def26a002299a67ad92ce3cfa37f642b7b`, from
  `deancyl/s9180-RootMyGalaxy-MemTonic`
  `patch/KernelSU-v3.3.2-samsung-kdp-rkp-defex.patch` (GPL-3.0). It applies
  cleanly to tag v3.3.2 and adds Samsung KDP credential handling, DEFEX
  synchronization, RKP-safe kprobe/kretprobe fallbacks, no-patch-text mode for
  Exynos EL2, and `ksud late-load --ephemeral` daemon staging.
- `tools/ksu-332/patches/0002-soft-reboot-module-effective.patch`, 2,950 B,
  SHA-256 `5bb33c55c0ba062db7d27492cbdc8a59ba2770ca22a8df27d3114a0b6d3619a9`
  (the patch carried by `tools/ksu-331/` from `NanoTurtle1145/root-my-s24`).
  It applies cleanly on v3.3.2 plus patch 0001 and keeps `ksud soft-reboot`
  module-effective under Samsung KDP.

The build workflow is `.github/workflows/ksu-332.yml` (manual dispatch only;
nothing is published automatically). It compiles the LKM with `CONFIG_KSU=m`,
`CONFIG_KSU_SAMSUNG_KDP=y`, `CONFIG_KSU_SAMSUNG_RKP=y`,
`CONFIG_KSU_SAMSUNG_DEFEX=y`, `CONFIG_KSU_SAMSUNG_NO_PATCH_TEXT=y`, DDK
`ghcr.io/ylarod/ddk-min:android14-6.1-20260313`, vermagic
`6.1.162-android14-11`, strips debug info, rewrites `module_layout` CRC to the
GKI `android14-6.1` value `0xea759d7f`, and embeds the LKM into `ksud`.

Build verification (workflow run
[`50470880183`](https://github.com/itselinachan/time-my-galaxy/actions/runs/50470880183),
commit `08dc24af97a366cd437730c2058956cdfe734799`):

| Artifact | Bytes | SHA-256 |
| --- | ---: | --- |
| `tools/ksu-332/patches/0001-samsung-kdp-rkp-defex.patch` | 38815 | `63913c047a451a2918dc75bf6d1100def26a002299a67ad92ce3cfa37f642b7b` |
| `tools/ksu-332/patches/0002-soft-reboot-module-effective.patch` | 2950 | `5bb33c55c0ba062db7d27492cbdc8a59ba2770ca22a8df27d3114a0b6d3619a9` |
| built `kernelsu.ko` (stripped) | 502216 | `7846078addbc461369ae795b51180806627c429a2e9f6b95aa854816d49b6514` |
| `payloads/ksud-332-6.1.162-android14-11` | 5527992 | `83a489bf205ed18087eaece8a9e1a226cbc795fc9cf281bbbd5eb697e775ad0e` |

Checks performed on the built artifacts:

- The LKM ELF is AArch64 relocatable, `.modinfo` has vermagic exactly
  `6.1.162-android14-11 SMP preempt mod_unload modversions aarch64` and
  `license=GPL`; `__versions` is 64 bytes with only `module_layout` CRC
  `0xea759d7f`.
- Samsung symbols are compiled in (`ksu_samsung_kdp_init`,
  `ksu_samsung_defex_init`, `ksu_samsung_kdp_commit_creds`,
  `samsung_sucompat_kprobes_registered`, `ksu_patch_text`, etc.);
  `register_kprobe`/`register_kretprobe` are imported for the RKP fallback;
  strings include `Samsung KDP credential`, `Samsung DEFEX credential`,
  `patch_text disabled for this Samsung target` and `KernelSU version 32767`.
- The raw-deflate rust-embed blob at offset `0x3445e` in `ksud` inflates to
  exactly the built `kernelsu.ko` (502,216 bytes, same SHA-256).
- `ksud` reports `3.3.2 (uapi: 7)`, contains `allow-shell`, `ephemeral`, the
  `ephemeral late-load complete; skipping ksud installation and /data/adb`
  path, `/data/local/tmp/.ksud-stage`, `soft-reboot` and the unload command.
- `scripts/verify_ksu.sh` pins the built helper SHA-256 and checks helper
  strings plus Provider, ManagerPin, PayloadChannel, CustomPayload,
  `page_tools.xml` and `wroot_stage` integration.
- Payload channel rebuild (workflow run
  [`50471539093`](https://github.com/itselinachan/time-my-galaxy/actions/runs/50471539093))
  updated the signed `payloads` release: manifests for those three SM-A376B
  builds advertise `['kernelsu', 'kernelsu-next', 'kernelsu-331',
  'kernelsu-332', 'sukisu-nova']`, carry `ksud-332` with the SHA-256 above,
  have valid RSA signatures, and their payload archives contain `ksud-332`
  byte-for-byte; the signed index signature also verifies.

Official manager pin for this provider (`Provider.KSU332`):

- package `me.weishu.kernelsu`, versionCode `32767`, version `v3.3.2`
- `KernelSU_v3.3.2_32767-release.apk`, 14,877,611 B, sha256
  `6ec8cf9be90b88328e9298702b43be42c1d12f8843c34dddf8de6bee38115790`
- URL `https://github.com/tiann/KernelSU/releases/download/v3.3.2/KernelSU_v3.3.2_32767-release.apk`
- late-load args `--ephemeral --allow-shell`

Risk and rollback for v3.3.2: a failed load can panic or freeze the device;
keep Power + Volume Down (~10 s) ready. To return to the proven setup, open the
app, switch **KernelSU 3.3.2 KDP** off (select v3.2.5) and run again so
ManagerPin reinstalls 32525 and stages the v3.2.5 helper. To remove the option
from the repo/payloads entirely, revert the v1.7.9 commit, delete
`payloads/ksud-332-6.1.162-android14-11`, and push a `payloads:` commit (or
revert to backup branch `backup/pre-ksu-332-provider`).

## Experimental KernelSU v3.3.2 late-load diagnostics (v1.7.10)

Release **v1.7.10** keeps the default on v3.2.5 and the v3.3.2 provider opt-in,
but addresses the first SM-A556E v3.3.2 run stalling after helper
`bind mounted`: the patched v3.3.2 `late-load` runs synchronously and its stage
scripts share a 35 s deadline, while the helper only polled `wr_load.log` for
30 s and `wr_install_daemon()` only runs after `late_rc=` appears. The helper
now:

- polls up to 120 s (tail 16 KiB of `wr_load.log`), keeping the app's 6 minute
  supervision limit;
- records helper start, late-load start and late-load return uptime values;
- starts a `KernelSU:V` logcat follower and `dmesg -w` follower before the
  module load, writing `/data/local/tmp/wr/ksu_logcat.txt` and
  `/data/local/tmp/wr/ksu_kmsg_live.txt`; both are stopped when the outer helper
  returns.

Diagnostics export now pulls those two files whole and appends runtime state:
`/proc/uptime`, `/proc/modules`, `ps -A`, `logcat -d -b all -s KernelSU:V`,
`dmesg`, `/data/adb` and module script listings. Shell reads are tried first
and root is used only when live root exists and the shell read errors or is
refused. No default provider or manager pin changes.

Risk and rollback for v1.7.10: this only changes the app/helper and diagnostics;
a failed v3.3.2 load can still freeze or panic the phone, so keep Power +
Volume Down (~10 s) ready. The pre-change state is preserved on backup branch
`backup/pre-ksu-332-diagnostics` at commit
`20afb5b8a10b4db6064ef7c65fd7c31e59afd748` (release v1.7.9). To roll back, switch
the provider back to v3.2.5 and run again (ManagerPin reinstalls 32525), or
reinstall the v1.7.9 APK; to restore the previous helper payload bundle,
re-run the Payloads workflow on `20afb5b`. The experimental v3.3.2 provider
itself is still not device-verified on SM-A376B or SM-A556E.

## Wroot marker and KRW fallback (v1.7.11)

The first SM-A556E v1.7.10 run on payload rev 14 got past staging and
`discover_page_types`, then failed at the wroot pipe bootstrap with
`[-] wroot: no candidate returned the marker magic` and
`pipe bootstrap failed; nothing planted ... -- parking without reap`.
That happens before `wr_stage` and before the helper or `ksud late-load` is
ever launched, so it is not the v3.3.2 late-load hang. The trace showed a
single marker-window candidate whose page read back stale log text instead of
the marker magic, which means the `madvise(DONTNEED)`/store sequence had not
necessarily faulted the marker page inside the window.

v1.7.11 changes the wroot bring-up in two ways:

- `wr_mark_reset()` allocates a fresh marker mapping for each trace attempt,
  pre-touches the PTE/data page, releases only the data page, and then traces
  the marker store. The scan should therefore see the marker allocation as
  the sole order-0 page fault in that window.
- if the pipe bootstrap still fails, the payload no longer parks immediately:
  it logs `pipe bootstrap missed; trying the legacy krw route` and runs the
  existing KRW/ashmem route. `TK_KRW=0` or `TK_NO_KRW_FALLBACK=1` disables the
  automatic fallback; `TK_KRW=1` still forces KRW directly.

This changes only the exploit/helper and app version; the default v3.2.5
provider, manager pins, and opt-in v3.3.2 LKM are unchanged. Risk and rollback:
a failed plant can leave held zombie nodes, so reboot before retrying after a
parked run and keep Power + Volume Down (~10 s) ready for a frozen load. To
roll back, switch the provider to v3.2.5, reinstall the v1.7.10 APK, and
restore the pre-v1.7.11 payload bundle from backup branch `backup/pre-v1.7.11`
at `26f929030a432060696e5c11f65e8f0398e8356a` (or republish Payloads from that
commit). The bundle is at
`/storage/emulated/0/Project11/backup/time-my-galaxy-nova/pre-v1.7.11.bundle`
SHA-256 `abf3e9bef8530598145bd2985f8648d8e9067769f1f5ecaf243a186f5aeed0d1`.

## Experimental SukiSU-Nova v3.0.0 KDP provider (opt-in, v1.7.8)

Release **v1.7.8** adds an opt-in `sukisu-nova` provider for payloads whose
kernel release is `6.1.162-android14-11`. The default provider remains the
proven Samsung-patched v3.2.5. Switching to SukiSU-Nova requires an explicit
confirmation dialog on Tools, pins the official SukiSU-Nova v3.0.0 manager
(`com.sukisu.nova`, versionCode 35000) and stages `ksud-nova`. Switching back
to v3.2.5 reinstalls manager 32525 and removes `com.sukisu.nova` on the next
run.

Source: `https://github.com/SukiSU-Nova/SukiSU-Nova`, tag `v3.0.0`, commit
`c60f21b9e00e35e898f8d21e0612465b76b9beec` (tag commit count 4001, GPL-3.0,
UAPI 6). The Samsung KDP/RKP/DEFEX/no-patch-text patch is
`patches/sukisu-nova-samsung-kdp-rkp-defex.patch` from `HazY-Codes/UmamiRoot`
(commit `65c05a081a4feeff76b3b270a18fba9f385af5e9`, GPL-3.0), SHA-256
`55fe2ba4c3bad32065722154c490b4ca9d29875493d3b7d70219af2a68ed9ed1`. The LKM
is compiled with `CONFIG_KSU=m`, `CONFIG_KPM=y`, `CONFIG_KSU_SAMSUNG_KDP=y`,
`CONFIG_KSU_SAMSUNG_RKP=y`, `CONFIG_KSU_SAMSUNG_DEFEX=y`,
`CONFIG_KSU_SAMSUNG_NO_PATCH_TEXT=y`, DDK
`ghcr.io/ylarod/ddk-min:android14-6.1-20260313`, vermagic
`6.1.162-android14-11` and GKI `module_layout` CRC `0xea759d7f`. The official
`ksuinit-aarch64` and six BuiltZygisk assets extracted from the pinned official
v3.0.0 `ksud-aarch64-linux-android` are embedded alongside the LKM. Patches and
notices are in `tools/sukisu-nova/`; workflow `.github/workflows/sukisu-nova.yml`
builds the artifacts (manual dispatch only; nothing is published automatically).

The official v3.0.0 `lkm-aarch64-android14-6.1_kernelsu.ko` is stock upstream
and is NOT used: it lacks Samsung KDP/RKP/DEFEX and no-patch-text handling.

Official manager pin for this provider (`Provider.SUKISU`):

- package `com.sukisu.nova`, versionCode `35000`, version `v3.0.0`
- `SukiSU_Nova_v3.0.0_35000-arm64-v8a-release.apk`, 12,016,450 B, sha256
  `1202adb835a64d8b3df703da7884a2966f8728c131cffb29fb5f48d31d81ac85`
- URL `https://github.com/SukiSU-Nova/SukiSU-Nova/releases/download/v3.0.0/SukiSU_Nova_v3.0.0_35000-arm64-v8a-release.apk`
- late-load args `--allow-shell`

Build verification (workflow run
[`50103633642`](https://github.com/itselinachan/time-my-galaxy/actions/runs/50103633642),
commit `2cc4a10432c47266dfa77db256b2ab9fadd72375`):

| Artifact | Bytes | SHA-256 |
| --- | ---: | --- |
| `tools/sukisu-nova/patches/0001-samsung-kdp-rkp-defex.patch` | 58839 | `55fe2ba4c3bad32065722154c490b4ca9d29875493d3b7d70219af2a68ed9ed1` |
| built `kernelsu.ko` (stripped) | 714752 | `cc8a90e64e1690fc35354e4474cf4935f9a19c450ff5c9abb4da3557d8966fb7` |
| `payloads/ksud-nova-6.1.162-android14-11` | 7339848 | `ac398947ffa0d353b96254238d46e1ace312fc02e807d16d22043b9a746444ac` |

Checks performed on the built artifacts:

- Source pinned to SukiSU-Nova `v3.0.0` commit
  `c60f21b9e00e35e898f8d21e0612465b76b9beec`, tag commit count 4001, and the
  Samsung patch SHA-256 verified before applying.
- LKM reports `-- SukiSU-Nova version: 35000`, `com.sukisu.nova`, KPM enabled;
  ELF64 AArch64 relocatable module, vermagic
  `6.1.162-android14-11 SMP preempt mod_unload modversions aarch64`,
  `__versions` with `module_layout` CRC `0xea759d7f` only; exports
  `ksu_samsung_kdp_init`, `ksu_samsung_defex_init` and `ksu_samsung_rkp_init`;
  `ksu_patch_text` compiles to the `-EOPNOTSUPP` stub (`live patching disabled
  on Samsung EL2` string present); `check_symbol` passes against the DDK
  vmlinux.
- `ksud` reports `3.0.0 (uapi: 6)`, contains `allow-shell`, `soft-reboot` and
  `com.sukisu.nova`, contains no `ephemeral` flag, and embeds the built LKM
  byte-for-byte (verified at `.rodata` offset `0x41a8e`). Official
  `ksuinit-aarch64` SHA-256 `8ccf81d3...ea1763` and official v3.0.0
  `ksud-aarch64-linux-android` SHA-256 `61e81ce1...2e908f` were verified
  before extracting the six BuiltZygisk assets.
- `scripts/verify_ksu.sh` pins the built helper SHA-256 and checks the helper
  strings plus provider, ManagerPin, PayloadChannel, CustomPayload and
  `wroot_stage` integration.

Risk and rollback for SukiSU-Nova: a failed load can panic or freeze the device;
keep Power + Volume Down (~10 s) ready. To return to the proven setup, open the
app, switch **SukiSU-Nova 3.0.0 KDP** off (select v3.2.5) and run again so
ManagerPin reinstalls 32525, removes `com.sukisu.nova`, and stages the v3.2.5
helper. To remove the option from the repo/payloads entirely, revert the v1.7.8
commit, delete `payloads/ksud-nova-6.1.162-android14-11`, and push a `payloads:`
commit (or revert to backup branch `backup/pre-sukisu-nova-provider` at
`ad99e33`).

## Stock v3.3.2 assets examined (stock LKM not shipped)

Source: `https://github.com/tiann/KernelSU`, tag `v3.3.2`, tag commit
`fdd2012b811825045f757d6dc502707558f140f7` (2026-12-12).

| Asset | Bytes | SHA-256 |
| --- | ---: | --- |
| `KernelSU_v3.3.2_32767-release.apk` (manager, versionCode 32767) | 14877611 | `6ec8cf9be90b88328e9298702b43be42c1d12f8843c34dddf8de6bee38115790` |
| `ksud-aarch64-linux-android` (`3.3.2 (uapi: 7)`) | 6976520 | `6f8bea8ebd31517fa78b0f49855d2eec1505d4bc9891fc1e565d760a3d12833c` |
| `lkm-aarch64-android14-6.1_kernelsu.ko` (reference LKM) | 484200 | `47bca54a1312e160545e526aad6a76fe0f8e6748cc155cbdcae0344a22d4c10d` |

The release `ksud` embeds stock LKMs for KMIs `android12-5.10` through
`android17-6.18`; `uapi/supercall.h` defines `KERNEL_SU_UAPI_VERSION = 7`.
The source-level security fixes verified during the attempt (timing
side-channel PR `#3938` closed 2026-10-29; `96770dfb8` execveat
`selinux_setup`; `0f58f12c2`, `e9ef3540a`, `2a8722f45`, `4fa3fc726`,
`5984b158f`, `9041b5402`; CVE-2026-43499 is mainline `rtmutex`
`remove_waiter()` and out of scope) are real, but unusable here without the
Samsung LKM port.

## Restored legacy pins (shipped in v1.7.6)

Manager pin (`Provider.LEGACY`):

- package `me.weishu.kernelsu`, versionCode `32525`, version `v3.2.5`
- `KernelSU_v3.2.5_32525-release.apk`, 9,083,665 B, sha256
  `1417081413bf7ab1de8e440ecbcb62685037c8f28f048f0f8b79e305b31ab916`
- URL `https://github.com/tiann/KernelSU/releases/download/v3.2.5/KernelSU_v3.2.5_32525-release.apk`
- late-load args `--ephemeral --allow-shell`

Legacy helpers (`payloads/ksud-*`, Samsung-patched):

| File | SHA-256 |
| --- | --- |
| `ksud-5.15.197-android13-8-34343818-abS911BXXUAGZIF` | `3487bde89b33043bd6aa09db68d21a6375aaa126e131fda53b6f6318327b0081` |
| `ksud-6.1.128-android14-11-32532371-abX210XXSCEZEB` | `2678c3ec03e898a098678f8b4d254d8e10f19481c20e8d3896fd92630b7a37bb` |
| `ksud-6.1.138-android14-11` | `5cd19258692d87743a92078b25b40974d07e30a4f7e7dbeb10777ae039db7c7c` |
| `ksud-6.1.145-android14-11-abX236BXXS7BZI3` | `04823cfcb16a7dd1fecd311a89528903e2cc6eae186463eee3a2e92c27ababd9` |
| `ksud-6.1.157-android14-11` | `cad53d0ddea50299afd169614cedb05f81ecad51d8278b0f37579495b34b7a8e` |
| `ksud-6.1.162-android14-11` | `5cd19258692d87743a92078b25b40974d07e30a4f7e7dbeb10777ae039db7c7c` |
| `ksud-6.1.162-android14-11-abX236BXXU7CZK7` | `5cd19258692d87743a92078b25b40974d07e30a4f7e7dbeb10777ae039db7c7c` |
| `ksud-6.6.127-android15-8-abA566BXXSFDZK1-4k` | `df8f96264b23f3cb493ff5e765ae737ca654acdbb68c748a486062a6da640512` |

KernelSU-Next 3.4.2 helpers (`payloads/ksud-next-*`, 7 files, unchanged):
`679504dd4e104dc1a296ed4ec795b5a5f3e808c2bd345a7ecfa201b40f1dca1d`.

Fork-only changes kept in v1.7.6:

- `PayloadChannel.BASE`, `UpdateCheck.API`, `BuildConfig.REPO_URL` point to
  `itselinachan/time-my-galaxy`.
- Payload signing rotated to a fork RSA-4096 self-signed cert
  `CN=Time-My-Galaxy Fork Payload Signing, O=itselinachan`; PEM sha256
  `56176e21eb4639069bde0ad2344230a2a977584ea9d0fb5de13bbe5e39b3f2bb`,
  fingerprint SHA-256
  `F3:EE:95:34:5E:A2:9E:C7:43:81:70:F3:F0:F6:B7:E3:DA:34:17:E9:53:26:0E:C7:A5:17:76:C2:BB:58:E6:CF`.
  Private key is stored only as repo secret `PAYLOAD_SIGNING_KEY_B64`.
- `exploit/src/wroot_stage.c` keeps the robust `late_rc=` fallback trigger for
  the daemon install.
- Workflows: `scripts/verify_ksu.sh`, `.github/workflows/ci.yml`,
  `.github/workflows/publish-release.yml`, and PEM-secret `payloads.yml`.
- Version v1.7.6: `versionCode 15`, `versionName 1.7.6`.
- Version v1.7.8: `versionCode 17`, `versionName 1.7.8` (adds the opt-in
  experimental SukiSU-Nova v3.0.0 Samsung KDP provider).
- Version v1.7.9: `versionCode 18`, `versionName 1.7.9` (adds the opt-in
  experimental Samsung-patched KernelSU v3.3.2 KDP provider; default unchanged).
- Version v1.7.10: `versionCode 19`, `versionName 1.7.10` (extends the helper
  late-load wait to 120 s and adds pre-load logcat/dmesg plus runtime-state
  diagnostics; default provider and pins unchanged).
- Version v1.7.11: `versionCode 20`, `versionName 1.7.11` (fresh marker mapping
  for the wroot trace window and automatic fallback to the legacy KRW route
  when the pipe bootstrap misses; default provider and pins unchanged).
- Version v1.7.7: `versionCode 16`, `versionName 1.7.7` (added the opt-in
  experimental 3.3.1 KDP provider; default provider unchanged).

## Backups and rollback

Backups created before the v3.3.2 attempt:

```sh
git branch backup/pre-ksu-v3.3.2 2683b96cf889e2b2d6e6d974ede16a830cd99d89
git bundle create /storage/emulated/0/Project11/backup/time-my-galaxy-rollback/upstream-pre-upgrade.bundle main
mkdir -p /storage/emulated/0/Project11/backup/time-my-galaxy-rollback/files
cp app/src/main/java/dev/lukag/timemygalaxy/{Provider,PayloadChannel,UpdateCheck}.java \
   app/src/main/res/raw/payload_signing.pem app/src/main/res/layout/page_tools.xml \
   app/build.gradle exploit/src/wroot_stage.c exploit/src/wr_timerfd.c README.md \
   .github/workflows/payloads.yml .github/workflows/release.yml tools/pack_payloads.py \
   /storage/emulated/0/Project11/backup/time-my-galaxy-rollback/files/
sha256sum payloads/ksud-* payloads/ksud-next-* \
   > /storage/emulated/0/Project11/backup/time-my-galaxy-rollback/SHA256SUMS.original
```

To inspect the v3.3.2 attempt: GitHub branch `attempt/ksu-v3.3.2` (commit
`deb806470ede4d7daa9fb59d437f4ebfc398f75d`). Its release
`v1.7.5-ksu3.3.2` was deleted and its payload release replaced by the v1.7.6
payload rebuild.

Backups created before adding the experimental v3.3.2 provider:

- local branch `backup/pre-ksu-332-provider` at `ccebc6a` (pre-3.3.2 `main`)
- bundle `/storage/emulated/0/Project11/backup/time-my-galaxy-nova/pre-ksu-332-provider.bundle`
  (SHA-256 `e861ef20a738cfeb21ddb83c336d35971dc43380f896973a008dc62cf66617d1`).

Backups created before v1.7.10 helper diagnostics:

- branch `backup/pre-ksu-332-diagnostics` at `20afb5b` (v1.7.9 `main`)
- bundle `/storage/emulated/0/Project11/backup/time-my-galaxy-nova/pre-ksu-332-diagnostics.bundle`
  (SHA-256 `46f82d2a42372f5ade912fdbca4fc92adc12b274caef5509f356af9da6563053`).

Backups created before v1.7.11 wroot/KRW fallback changes:

- branch `backup/pre-v1.7.11` at `26f9290` (v1.7.10 `main`)
- bundle `/storage/emulated/0/Project11/backup/time-my-galaxy-nova/pre-v1.7.11.bundle`
  (SHA-256 `abf3e9bef8530598145bd2985f8648d8e9067769f1f5ecaf243a186f5aeed0d1`).

Rollback of the fork itself: revert the v1.7.6 commit on `main` or restore the
pre-upgrade tree from `backup/pre-ksu-v3.3.2` / the bundle above. The original
`MocLG/Time-My-Galaxy` repository is untouched.

## Verification commands

```sh
# Hashes, Provider pin, --ephemeral flags, fork URLs and cert
bash scripts/verify_ksu.sh

# Released APK (after publish-release.yml)
curl -fsSL -O https://github.com/itselinachan/time-my-galaxy/releases/download/v1.7.6/Time-My-Galaxy-1.7.6-debug.apk
curl -fsSL -O https://github.com/itselinachan/time-my-galaxy/releases/download/v1.7.6/SHA256SUMS.txt
sha256sum -c SHA256SUMS.txt

# Payload channel signatures
curl -fsSL -O https://github.com/itselinachan/time-my-galaxy/releases/download/payloads/index.json
curl -fsSL -O https://github.com/itselinachan/time-my-galaxy/releases/download/payloads/index.json.sig
openssl x509 -in app/src/main/res/raw/payload_signing.pem -pubkey -noout > cert.pub
openssl dgst -sha256 -verify cert.pub -signature index.json.sig index.json
```

## SHA-256 manifest (shipped v1.7.6)

| Artifact | SHA-256 |
| --- | --- |
| `KernelSU_v3.2.5_32525-release.apk` (upstream manager pin) | `1417081413bf7ab1de8e440ecbcb62685037c8f28f048f0f8b79e305b31ab916` |
| `payloads/ksud-*` (8 Samsung-patched legacy helpers) | see table above |
| `payloads/ksud-next-*` (7 files) | `679504dd4e104dc1a296ed4ec795b5a5f3e808c2bd345a7ecfa201b40f1dca1d` |
| fork `payload_signing.pem` | `56176e21eb4639069bde0ad2344230a2a977584ea9d0fb5de13bbe5e39b3f2bb` |
| `upstream-pre-upgrade.bundle` | `45d129dbf087ca5b9cece61f3adf3c8c47b4d84c9e4d73fe7785f0af8eaf2033` |
| fork release APK `Time-My-Galaxy-1.7.6-debug.apk` | recorded in the release's `SHA256SUMS.txt` |
| `KernelSU_v3.3.1_32680-release.apk` (experimental v3.3.1 manager pin) | `b4a059ace71de2fa65cc7f12b1c58d55fc23ab25e057ee4230ce779742abe450` |
| `payloads/ksud-331-6.1.162-android14-11` (experimental Samsung KDP helper) | `f1c316357648e4439e3323c62aa6795c30297075fa5bc25115ab21dfb1a3ba3e` |
| `KernelSU_v3.3.2_32767-release.apk` (experimental v3.3.2 manager pin) | `6ec8cf9be90b88328e9298702b43be42c1d12f8843c34dddf8de6bee38115790` |
| `payloads/ksud-332-6.1.162-android14-11` (experimental Samsung KDP helper) | `83a489bf205ed18087eaece8a9e1a226cbc795fc9cf281bbbd5eb697e775ad0e` |
| `payloads/ksud-nova-6.1.162-android14-11` (experimental SukiSU-Nova helper) | `ac398947ffa0d353b96254238d46e1ace312fc02e807d16d22043b9a746444ac` |
