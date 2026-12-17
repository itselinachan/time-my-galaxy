# KernelSU v3.3.1 + Samsung KDP/RKP/DEFEX (experimental)

This directory carries the source patches used by `.github/workflows/ksu-331.yml`
to build an **experimental** Samsung-safe KernelSU v3.3.1 kernel module and
`ksud` helper for the `android14-6.1` KMI.

Provenance:

- Upstream KernelSU tag `v3.3.1`, commit `0c0fdb960178fa12d80d6cbcfdcb6ad8be6a865d`
  (GPL-3.0).
- `patches/0001-samsung-kdp.patch` is adapted from
  `NanoTurtle1145/root-my-s24` `tools/ksu-kdp/patches/0001-samsung-kdp.patch`
  (which credits `Reallyliked21/dzj3-ksu-331-kdp` and BakaSU's Samsung port,
  MIT; see the upstream project notices). It adds KDP credential handling,
  RKP-safe kprobe/kretprobe fallback hooks, DEFEX synchronization, and
  no-patch-text mode for Exynos EL2.
- `patches/0002-soft-reboot-module-effective.patch` is from the same
  RootMyS24 tree and turns `soft-reboot` into a zygote restart plus module
  stages instead of init `stop/start`, which can become a real reboot on KDP.

See `NOTICE` for credits/SHA-256 hashes and `LICENSE` for the GPL-3.0 text
of the patched KernelSU v3.3.1 source. Both patches are applied to a clean
v3.3.1 checkout in CI. The LKM is compiled
with `CONFIG_KSU_SAMSUNG_KDP=y`, `CONFIG_KSU_SAMSUNG_RKP=y`,
`CONFIG_KSU_SAMSUNG_DEFEX=y`, and `CONFIG_KSU_SAMSUNG_NO_PATCH_TEXT=y`, using
DDK `ghcr.io/ylarod/ddk-min:android14-6.1-20260313`, with vermagic
`6.1.162-android14-11` and GKI `module_layout` CRC `0xea759d7f`.

**Experimental:** no Samsung-safe v3.3.1 module has been verified on SM-A376B
hardware yet. It is opt-in only; the default provider remains the proven
Samsung-patched v3.2.5. Keep a hard-reboot path (Power + Volume Down ~10 s).

Built artifacts (workflow run `50091540991`, commit `1baee10`):

- LKM `kernelsu.ko`: 430,856 B, SHA-256
  `aa485225153ef91ddefa7075fee0af56ae5bf71779f3b7aedfda9355393a13db`
- `payloads/ksud-331-6.1.162-android14-11`: 5,150,248 B, SHA-256
  `f1c316357648e4439e3323c62aa6795c30297075fa5bc25115ab21dfb1a3ba3e`
  (contains the exact LKM above as a raw-deflate blob; reports
  `3.3.1 (uapi: 5)`).
