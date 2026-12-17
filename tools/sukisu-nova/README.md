# SukiSU-Nova v3.0.0 + Samsung KDP/RKP/DEFEX (experimental)

This directory carries the source patch used by
`.github/workflows/sukisu-nova.yml` to build an **experimental** Samsung-safe
SukiSU-Nova v3.0.0 kernel module and `ksud` helper for the `android14-6.1`
KMI.

Provenance:

- Upstream SukiSU-Nova tag `v3.0.0`, commit
  `c60f21b9e00e35e898f8d21e0612465b76b9beec` (GPL-3.0, release versionCode
  `35000`, UAPI `6`, manager package `com.sukisu.nova`).
- `patches/0001-samsung-kdp-rkp-defex.patch` is from
  `HazY-Codes/UmamiRoot` `patches/sukisu-nova-samsung-kdp-rkp-defex.patch`
  (commit `65c05a081a4feeff76b3b270a18fba9f385af5e9`, GPL-3.0). It applies
  cleanly to the v3.0.0 tag and adds Samsung KDP, DEFEX, RKP
  kprobe/kretprobe fallbacks and no-patch-text mode, plus the userspace
  late-load staging/partition/soft-reboot changes.

See `NOTICE` for credits and SHA-256 hashes and `LICENSE` for the GPL-3.0 text
of the patched SukiSU-Nova v3.0.0 source. The LKM is compiled with
`CONFIG_KSU=m`, `CONFIG_KPM=y`, `CONFIG_KSU_SAMSUNG_KDP=y`,
`CONFIG_KSU_SAMSUNG_RKP=y`, `CONFIG_KSU_SAMSUNG_DEFEX=y`,
`CONFIG_KSU_SAMSUNG_NO_PATCH_TEXT=y`, using DDK
`ghcr.io/ylarod/ddk-min:android14-6.1-20260313`, with vermagic
`6.1.162-android14-11` and GKI `module_layout` CRC `0xea759d7f`. The pinned
official `ksuinit-aarch64` and BuiltZygisk assets extracted from the pinned
official v3.0.0 `ksud-aarch64-linux-android` are embedded alongside the LKM.

**Experimental:** no Samsung-safe SukiSU-Nova module has been verified on
SM-A376B hardware yet. It is opt-in only; the default provider remains the
proven Samsung-patched v3.2.5. Keep a hard-reboot path (Power + Volume Down
~10 s).

Built artifacts from workflow run
[`50103633642`](https://github.com/itselinachan/time-my-galaxy/actions/runs/50103633642)
at commit `2cc4a10432c47266dfa77db256b2ab9fadd72375`:

- LKM `kernelsu.ko` (stripped): 714,752 B, SHA-256
  `cc8a90e64e1690fc35354e4474cf4935f9a19c450ff5c9abb4da3557d8966fb7`.
  ELF64 AArch64 relocatable module; vermagic
  `6.1.162-android14-11 SMP preempt mod_unload modversions aarch64`;
  `__versions` holds only `module_layout` with CRC `0xea759d7f`; exports
  `ksu_samsung_kdp_init`, `ksu_samsung_defex_init` and `ksu_samsung_rkp_init`;
  `ksu_patch_text` is the no-patch-text stub that returns `-EOPNOTSUPP`
  (`live patching disabled on Samsung EL2` string present); `check_symbol`
  passed against the DDK vmlinux.
- `payloads/ksud-nova-6.1.162-android14-11`: 7,339,848 B, SHA-256
  `ac398947ffa0d353b96254238d46e1ace312fc02e807d16d22043b9a746444ac`.
  Reports `3.0.0 (uapi: 6)`, contains `allow-shell`, `soft-reboot` and
  `com.sukisu.nova`, does not contain `ephemeral`, and embeds the built LKM
  byte-for-byte (verified at `.rodata` offset `0x41a8e`) plus the pinned
  official `ksuinit-aarch64` and six BuiltZygisk assets extracted from the
  pinned official v3.0.0 `ksud-aarch64-linux-android`.
