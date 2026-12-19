# KernelSU v3.3.2 + Samsung KDP/RKP/DEFEX (experimental)

This directory carries the source patches used by `.github/workflows/ksu-332.yml`
to build an **experimental** Samsung-safe KernelSU v3.3.2 kernel module and
`ksud` helper for the `android14-6.1` KMI.

Provenance:

- Upstream KernelSU tag `v3.3.2`, commit
  `fdd2012b811825045f757d6dc502707558f140f7` (GPL-3.0, release versionCode
  `32767`, UAPI `7`, manager package `me.weishu.kernelsu`).
- `patches/0001-samsung-kdp-rkp-defex.patch` is from
  `deancyl/s9180-RootMyGalaxy-MemTonic` `patch/KernelSU-v3.3.2-samsung-kdp-rkp-defex.patch`
  (GPL-3.0, repo HEAD `25dd218ed3` at fetch time 2026-12-19). It applies
  cleanly to tag `v3.3.2` and is device-tested by its author on
  SM-S9180 (`S9180ZHS8FZG1`, kernel `5.15.189-android13-8-33413713`).
  It adds Samsung KDP credential handling, DEFEX synchronization, RKP-safe
  kprobe/kretprobe fallback hooks, no-patch-text mode for Exynos EL2, and
  `ksud late-load --ephemeral` daemon staging.
- `patches/0002-soft-reboot-module-effective.patch` is the same patch carried
  by `tools/ksu-331/` (from `NanoTurtle1145/root-my-s24`), applies cleanly
  on top of the v3.3.2 tree and avoids init `stop/start` turning
  `ksud soft-reboot` into a real reboot under Samsung KDP.

See `NOTICE` for credits and SHA-256 hashes and `LICENSE` for the GPL-3.0 text
of the patched KernelSU v3.3.2 source. Both patches are applied to a clean
v3.3.2 checkout in CI. The LKM is compiled with `CONFIG_KSU=m`,
`CONFIG_KSU_SAMSUNG_KDP=y`, `CONFIG_KSU_SAMSUNG_RKP=y`,
`CONFIG_KSU_SAMSUNG_DEFEX=y`, `CONFIG_KSU_SAMSUNG_NO_PATCH_TEXT=y`, using DDK
`ghcr.io/ylarod/ddk-min:android14-6.1-20260313`, with vermagic
`6.1.162-android14-11` and GKI `module_layout` CRC `0xea759d7f`.

**Experimental:** this v3.3.2 Samsung port has only been device-tested by its
author on SM-S9180 (android13-5.15), not on SM-A376B (android14-6.1). It is
opt-in only; the default provider remains the proven Samsung-patched v3.2.5.
Keep a hard-reboot path (Power + Volume Down ~10 s).
