# KernelSU v3.3.2 upgrade (fork `itselinachan/time-my-galaxy`)

Upstream source: `https://github.com/tiann/KernelSU`, tag `v3.3.2`
(tag commit `fdd2012b811825045f757d6dc502707558f140f7`, tagged 2026-12-12).
Fork base: `MocLG/Time-My-Galaxy` `main` at
`2683b96cf889e2b2d6e6d974ede16a830cd99d89`.

## Provenance and verified assets

Downloaded from the GitHub release `v3.3.2` and checked against both the local
SHA-256 and the release API `digest`:

| Asset | Bytes | SHA-256 |
| --- | ---: | --- |
| `KernelSU_v3.3.2_32767-release.apk` (manager, `me.weishu.kernelsu`, versionCode 32767) | 14877611 | `6ec8cf9be90b88328e9298702b43be42c1d12f8843c34dddf8de6bee38115790` |
| `ksud-aarch64-linux-android` (`3.3.2 (uapi: 7)`) | 6976520 | `6f8bea8ebd31517fa78b0f49855d2eec1505d4bc9891fc1e565d760a3d12833c` |
| `lkm-aarch64-android14-6.1_kernelsu.ko` (reference LKM, not committed) | 484200 | `47bca54a1312e160545e526aad6a76fe0f8e6748cc155cbdcae0344a22d4c10d` |

The release `ksud` embeds its LKM assets for KMI `android12-5.10`,
`android13-5.10`, `android13-5.15`, `android14-5.15`, `android14-6.1`,
`android15-6.6`, `android16-6.12` and `android17-6.18`; `late-load` selects
the KMI at runtime (`assets::get_asset_data("<kmi>_kernelsu.ko")`).

UAPI check: `uapi/supercall.h` in tag `v3.3.2` defines
`KERNEL_SU_UAPI_VERSION = 7`; the `ksud` binary reports `3.3.2 (uapi: 7)` and
the manager APK is the matching `v3.3.2` build (versionCode 32767). Kernel
module, `ksud` and manager therefore share UAPI 7. KernelSU-Next 3.4.2
(`ksud-next-*`, UAPI 5) is a separate provider and was left unchanged.

## Source-change summary

- `payloads/ksud-<release>` (8 files: 5.15.197, 6.1.128, 6.1.138, 6.1.145,
  6.1.157, 6.1.162 x2, 6.6.127): replaced the fork's per-release legacy
  binaries (old `3.2.5` plus custom 6.1.x builds; old hashes recorded in the
  rollback manifest) with the verified upstream `ksud-aarch64-linux-android`
  above. Layout is preserved; the packer still keys by kernel release.
- `payloads/ksud-next-*`: untouched (KernelSU-Next 3.4.2, sha256
  `679504dd4e104dc1a296ed4ec795b5a5f3e808c2bd345a7ecfa201b40f1dca1d`).
- `app/src/main/java/dev/lukag/timemygalaxy/Provider.java`: `LEGACY`
  provider updated from `32525 / v3.2.5 / 9_083_665 B` to
  `32767 / v3.3.2 / 14_877_611 B`, URL to the tiann `v3.3.2` release, hash to
  `6ec8cf…5790`, package remains `me.weishu.kernelsu`; late-load args changed
  from `--ephemeral --allow-shell` to `--allow-shell` because upstream v3.3.2
  `ksud` has no `--ephemeral` flag (passing it makes clap exit before loading).
- `exploit/src/wroot_stage.c`: both providers now pass `--allow-shell`;
  daemon installation via `ksud debug su` is triggered on any returned
  `late_rc=` (not only `late_rc=0`), because upstream v3.3.2 may fail its own
  install step in the kernel context while the module is already loaded.
- `exploit/src/wr_timerfd.c`: fallback late-load script also drops
  `--ephemeral`.
- Fork URLs: `PayloadChannel.BASE`, `UpdateCheck.API` and `BuildConfig.REPO_URL`
  point to `itselinachan/time-my-galaxy`.
- Payload signing: rotated to a new RSA-4096 self-signed X.509 certificate,
  `CN=Time-My-Galaxy Fork Payload Signing, O=itselinachan`, PEM sha256
  `56176e21eb4639069bde0ad2344230a2a977584ea9d0fb5de13bbe5e39b3f2bb`,
  fingerprint SHA-256
  `F3:EE:95:34:5E:A2:9E:C7:43:81:70:F3:F0:F6:B7:E3:DA:34:17:E9:53:26:0E:C7:A5:17:76:C2:BB:58:E6:CF`.
  Private key is stored only as repository secret `PAYLOAD_SIGNING_KEY_B64`.
  `.github/workflows/payloads.yml` checks the key matches the committed cert
  before packing. Old MocLG-signed payload caches fail verification and are
  re-fetched from this fork's `payloads` release.
- Version: `versionCode 14`, `versionName 1.7.5-ksu3.3.2`.
- Workflows: `scripts/verify_ksu.sh` + `.github/workflows/ci.yml` (hash/UAPI/
  flag checks and debug build); `.github/workflows/publish-release.yml`
  (builds and publishes debug APK + `SHA256SUMS.txt`); `payloads.yml` uses the
  direct PEM secret.
- DirtyFrag/Samsung fallback (`bootstrap.c`, `DfRoot.java`,
  `Provider.SAMSUNG`, `dfroot*.ko`) remains on diabl0w's `samsung-v2.2`
  manager and its `libksud.so`.

## Security review against the device baseline

Baseline carried into this review: ASKS v10.3 (20260911), ADP v3.6 (20260911),
SMR Oct-2026 R1, SPL 2026-10-05, kernel `6.1.162-android14-11`.

- Timing side-channel: PR #3938 "kernel: Mitigate selinux_hide timing
  side-channel exposure" is closed upstream (2026-10-29) and included in
  v3.3.2. No timing-side-channel regression is introduced in this fork; the
  generic LKM is loaded by the existing late-load path.
- `selinux_setup` exec: commit `96770dfb8` "Handle execveat selinux_setup exec
  on Android 17 QPR3 (#3911)" is in v3.3.2. `kernel/hook/syscall_event_bridge.c`
  handles `execveat` with non-empty path and `kernel/preinit/preinit.c` matches
  `/system/bin/init selinux_setup`; `kernel/supercall/dispatch.c` correctly
  marks preinit unavailable for late-load (no PID 1 `selinux_setup` observed).
- Syscall dispatch / late-load fixes in v3.3.2: `0f58f12c2` (`ksys_unshare` to
  `ksyscall`), `e9ef3540a` (6.19+ func change), `2a8722f45` (switch to init
  mount namespace during late-load), `4fa3fc726` (disable ksud execve hook in
  late-load), `5984b158f` (non-exported selinux symbols via kallsyms),
  `9041b5402` (require AVC `LOAD_POLICY` for sepolicy patching). Arm64
  dispatcher `ksu_syscall_dispatcher` validates `regs->syscallno` against its
  slot before restoring registers.
- CVE-2026-43499: mainline `rtmutex` `remove_waiter()` bug, not in KernelSU's
  late-load/LKM code shipped here; out of scope for this component upgrade
  (track it against the Samsung kernel's rtmutex backport).
- Device risk: upstream `v3.3.2` LKM has no Samsung no-patch-text/KDP delta;
  Exynos 2400/Samsung smoke test is still required. `ksud late-load` now runs
  upstream's non-ephemeral install step, which may return nonzero on
  DEFEX/SELinux devices after loading the module; the `late_rc=` fallback in
  `wroot_stage.c` keeps the `ksud debug su` daemon install path available.
  DirtyFrag still requires the separate diabl0w manager and is unchanged.

## Backups and rollback

Backups were created before editing:

```sh
cd /storage/emulated/0/Project11/tmg-upstream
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

Rollback locally (restores the upstream fork tree; binary ksud files come from
the backup branch/bundle):

```sh
cd /storage/emulated/0/Project11/tmg-upstream
git checkout backup/pre-ksu-v3.3.2 -- \
  app README.md exploit/src/wroot_stage.c exploit/src/wr_timerfd.c \
  .github/workflows/payloads.yml payloads/ksud-*
```

Rollback on GitHub: revert the upgrade commit on `main` (or push the restored
tree), delete the fork's `v1.7.5-ksu3.3.2` and `payloads` releases, restore the
old `payload_signing.pem`, drop `PAYLOAD_SIGNING_KEY_B64`, and re-run the
payload workflow. The original `MocLG/Time-My-Galaxy` repository is untouched.

## Verification commands

```sh
# Component hashes, UAPI string, embedded KMIs, removed --ephemeral, URLs
bash scripts/verify_ksu.sh

# Upstream asset provenance
sha256sum KernelSU_v3.3.2_32767-release.apk ksud-aarch64-linux-android \
  lkm-aarch64-android14-6.1_kernelsu.ko
grep -a '3.3.2 (uapi: 7)' payloads/ksud-6.1.162-android14-11
cmp ksud-aarch64-linux-android payloads/ksud-6.1.162-android14-11

# Payload channel signature (after workflow publishes the payloads release)
curl -fsSLO https://github.com/itselinachan/time-my-galaxy/releases/download/payloads/index.json
curl -fsSLO https://github.com/itselinachan/time-my-galaxy/releases/download/payloads/index.json.sig
openssl x509 -in app/src/main/res/raw/payload_signing.pem -pubkey -noout > cert.pub
openssl dgst -sha256 -verify cert.pub -signature index.json.sig index.json

# Release artifact (after workflow publishes the app release)
curl -fsSL -o app.apk https://github.com/itselinachan/time-my-galaxy/releases/download/v1.7.5-ksu3.3.2/Time-My-Galaxy-1.7.5-ksu3.3.2-debug.apk
sha256sum app.apk
```

## SHA-256 manifest

| File | SHA-256 |
| --- | --- |
| upstream `KernelSU_v3.3.2_32767-release.apk` | `6ec8cf9be90b88328e9298702b43be42c1d12f8843c34dddf8de6bee38115790` |
| upstream `ksud-aarch64-linux-android` | `6f8bea8ebd31517fa78b0f49855d2eec1505d4bc9891fc1e565d760a3d12833c` |
| upstream `lkm-aarch64-android14-6.1_kernelsu.ko` | `47bca54a1312e160545e526aad6a76fe0f8e6748cc155cbdcae0344a22d4c10d` |
| fork `payloads/ksud-*` (8 files) | `6f8bea8ebd31517fa78b0f49855d2eec1505d4bc9891fc1e565d760a3d12833c` each |
| fork `payloads/ksud-next-*` (7 files) | `679504dd4e104dc1a296ed4ec795b5a5f3e808c2bd345a7ecfa201b40f1dca1d` each |
| fork `app/src/main/res/raw/payload_signing.pem` | `56176e21eb4639069bde0ad2344230a2a977584ea9d0fb5de13bbe5e39b3f2bb` |
| backup bundle `upstream-pre-upgrade.bundle` | `45d129dbf087ca5b9cece61f3adf3c8c47b4d84c9e4d73fe7785f0af8eaf2033` |
| fork release APK `Time-My-Galaxy-1.7.5-ksu3.3.2-debug.apk` | filled by `publish-release.yml` (`SHA256SUMS.txt`) |
