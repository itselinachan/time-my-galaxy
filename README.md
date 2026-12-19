# Time-My-Galaxy

CVE-2026-98260 timerfd exploit with DirtyFrag support for Samsung devices.
Payloads are keyed by the Samsung PDA string from
`ro.build.version.incremental`.

The exploit runs as the Android shell user (uid 2000) and loads the selected
provider, Samsung-patched KernelSU 3.2.5 (`me.weishu.kernelsu`, UAPI 2),
KernelSU-Next 3.4.2 (`com.rifsxd.ksunext`), or the opt-in experimental
Samsung KDP KernelSU 3.3.1 (`me.weishu.kernelsu`, UAPI 5),
KernelSU 3.3.2 (`me.weishu.kernelsu`, UAPI 7) or SukiSU-Nova
3.0.0 (`com.sukisu.nova`, UAPI 6). It never runs inside
the app sandbox. The shell comes
from the app's own adb port when that is set up, and from Shizuku otherwise, so
only the first run on a device needs Shizuku.

Payloads are not bundled in the APK and are not needed to build it. On first
use the app downloads the signed bundle for the running build and keeps it for
offline use. The app needs Android 12 or newer. The green Material 3 interface
has three pages: Exploit, Tools, and History.

## Layout

- `app/` Android app sources and resources
- `payloads/<BUILD>/profile.json` per-build profile
- `payloads/ksud-<release>` Samsung-patched KernelSU helper per kernel release
  (embeds a single target LKM; the 6.1 helpers accept `--ephemeral` for DEFEX)
- `payloads/ksud-next-<release>` KernelSU-Next 3.4.2 helper per kernel release
- `payloads/ksud-331-<release>` experimental Samsung KDP KernelSU 3.3.1 helper
  (currently only `6.1.162-android14-11`)
- `payloads/ksud-332-<release>` experimental Samsung KDP KernelSU 3.3.2 helper
  (currently only `6.1.162-android14-11`)
- `payloads/ksud-nova-<release>` experimental Samsung KDP SukiSU-Nova 3.0.0
  helper (currently only `6.1.162-android14-11`)
- `exploit/` payload sources and build script
- `tools/` firmware porting and packing scripts, including `tools/ksu-331/`,
  `tools/ksu-332/` and `tools/sukisu-nova/` for the experimental 3.3.1, 3.3.2
  and SukiSU-Nova source patches and build provenance

## Build

The APK needs JDK 17 and Android SDK platform 35:

```sh
./build.sh
adb install -r app/build/outputs/apk/debug/app-debug.apk
```

Payload binaries are compiled separately and are not part of the APK:

```sh
./exploit/build.sh
```

Compiling payloads also needs `aarch64-linux-gnu-gcc`. A signed release APK
needs a keystore properties file:

```sh
./build.sh release /path/to/keystore.properties
```

## Payloads

Every build below has its own timerfd payload. A firmware that is not listed
has none: on a kernel other than 6.1 the app offers the DirtyFrag fallback
instead (see [Fallback root](#fallback-root)).

Supported builds:

| Build | Device | Build | Device |
| ----- | ------ | ----- | ------ |
| `S731BXXU9CZIF` | SM-S731B | `S731BXXS9CZJ2` | SM-S731B |
| `S731BXXS8BZG1` | SM-S731B | `S731BXXUACZJC` | SM-S731B |
| `S731BXXSBCZK3` | SM-S731B | `S731U1UES7BZF3` | SM-S731U1 |
| `S731NKSU9CZIF` | SM-S731N | `S731NKSS9BZH2` | SM-S731N |
| `A376BXXS6BZJ1` | SM-A376B | `A376BXXS7BZK1` | SM-A376B |
| `A376BXXU1AZB7` | SM-A376B | `A566BXXSFDZK1` | SM-A566B |
| `A556EXXUIEZJ1` | SM-A556E | `A556EXXSJEZK2` | SM-A556E |
| `A556BXXSJEZK2` | SM-A556B | `A376BXXU5BZI6` | SM-A376B |
| `X236BXXS7BZI3` | SM-X236B | `X236BXXU7CZK7` | SM-X236B |
| `S721BXXUEEZIF` | SM-S721B | `S721BXXUFEZJ6` | SM-S721B |
| `S721BXXSGEZK1` | SM-S721B | `S721WVLUEEZIF` | SM-S721W |
| `S911BXXUAGZIF` | SM-S911B |

Each build has a porter-generated `payloads/<BUILD>/profile.json`, and its
kernel release needs a `payloads/ksud-<release>` helper. A
`payloads/ksud-next-<release>` helper adds the KernelSU-Next provider to the
same release. A `payloads/ksud-331-<release>` helper adds the experimental
KernelSU 3.3.1 KDP provider to that release, a
`payloads/ksud-332-<release>` helper adds the experimental KernelSU 3.3.2 KDP
provider, and a `payloads/ksud-nova-<release>` helper adds the experimental
SukiSU-Nova 3.0.0 KDP provider. The packer keys all helpers by
kernel release, so one file covers every build with the same kernel. The legacy helper is a Samsung-patched
KernelSU build that embeds the LKM for its target release and keeps live text
patching disabled on Exynos EL2. It stays on the v3.2.5 base because upstream
v3.3.2 ships a stock LKM without Samsung KDP/RKP/DEFEX handling, which hard-locks
the device during late-load; the opt-in `ksud-332` helper instead uses the
Samsung-patched v3.3.2 source from `tools/ksu-332/`. The app downloads only
the manifest and bundle for the running build, verifies the signature and file
hashes, and stores them in app-private storage. If the server is unreachable,
the last saved bundle is verified again and used, so the first run needs
internet.

The packer also signs `index.json`, the catalogue shown under **Supported
builds**. The index is not needed to run an exploit. The porter's `verified`
flag is set only after a run succeeds on that firmware.

## Use

1. Start Shizuku as the shell user. Only the first run needs it: setting up the
   app's adb shell needs root, and root comes from that run.
2. Open the app and approve the automatic Shizuku prompt.
3. Tap **Run exploit**. The app stages the signed payload into
   `/data/local/tmp/wr` and plants it. Leave the phone idle for 10-120 s
   (the helper now waits up to 120 s for slow late-load stages); the app
   supervises for up to 6 minutes.
4. Wait for `done`. The app then shows **Root checks** (root, ksud, modules,
   manager) and saves the run to **History** (last 30 runs).

From the second run on, Shizuku does not have to be running at all, not even
after a reboot: staging, the plant, and every root command go over the app's
adb shell. The log names the transport it actually uses.

One plant per boot. Run is disabled until a real reboot. A soft reboot does not
clear the ledger.

**Copy log** copies the current log. **Root command** runs `su -c <command>`
and shows its output; **Run checks** repeats the root checks at any time and
never gates a run. **Restart SystemUI** (root) reloads the interface.
**Soft reboot** runs `ksud soft-reboot`: the kernel stays up and root stays
loaded.

**Export diagnostics** writes every `/data/local/tmp/wr` log (including the
helper's pre-load KernelSU logcat and live dmesg captures), the session log,
and runtime state (uptime, `/proc/modules`, process list, KernelSU logcat,
dmesg and `/data/adb` listing) to one uncapped file and opens the share sheet,
without needing root.

**Repair manager** pins the hash-checked manager for the selected provider
without touching `/data/adb`; switching provider swaps managers on the next
run.

**Authorize download mode** sets the DMC byte the bootloader reads before it
accepts Odin, for firmware whose Download Mode shows the D2 screen while a lock
is set. Power off and go straight to Download Mode afterwards, and authorize
again before each attempt. It needs root, changes only that byte, and is an
undocumented Samsung interface: it may not work everywhere and does not unlock
the bootloader.

**KernelSU-Next**, **KernelSU 3.3.1 KDP (experimental)**,
**KernelSU 3.3.2 KDP (experimental)** and **SukiSU-Nova
3.0.0 KDP (experimental)** on Tools select the provider: the choice decides
which `ksud` is staged, the late-load arguments, and which manager is pinned.
Each switch is offered only when the bundle carries `ksud-next`, `ksud-331`,
`ksud-332` or `ksud-nova`. Switching back to the default v3.2.5 provider is
always available and restores the v3.2.5 manager on the next run. Only one
manager is kept: selecting a provider removes the managers of the other
packages.

The 3.3.1 and 3.3.2 KDP options are opt-in and unverified on SM-A376B
hardware. The 3.3.1 option pins the official KernelSU v3.3.1 manager
(versionCode 32680) and loads a self-built v3.3.1 LKM with Samsung
KDP/RKP/DEFEX handling and live text patching disabled, built by
`.github/workflows/ksu-331.yml` from the patches in `tools/ksu-331/`. The 3.3.2
option pins the official KernelSU v3.3.2 manager (versionCode 32767, UAPI 7)
and loads a self-built v3.3.2 LKM with the same Samsung KDP/RKP/DEFEX and
no-patch-text handling, built by `.github/workflows/ksu-332.yml` from the
patches in `tools/ksu-332/`.

The SukiSU-Nova 3.0.0 KDP option is also opt-in and unverified on SM-A376B
hardware. It pins the official SukiSU-Nova v3.0.0 manager (versionCode 35000,
package `com.sukisu.nova`) and loads a self-built SukiSU-Nova v3.0.0 LKM with
Samsung KDP/RKP/DEFEX handling and live text patching disabled, built by
`.github/workflows/sukisu-nova.yml` from the patches in `tools/sukisu-nova/`.
Switching to it replaces the installed KernelSU/KernelSU-Next manager; switching
back to v3.2.5 reinstalls the v3.2.5 manager and removes `com.sukisu.nova`.

A failed experimental 3.3.1, 3.3.2 or SukiSU-Nova load can freeze or panic the
phone; keep Power + Volume Down (~10 s) ready. The default v3.2.5 provider is
untouched unless you choose one of them.

**Load custom zip** runs a bundle you supply, once. It holds `wr_timerfd`,
`wr_exec`, one of `ksud` / `ksud-next` / `ksud-331` / `ksud-332` /
`ksud-nova`, optionally `profile.json` and `tmg.json` (`{"build": "...",
"flavor": "kernelsu" | "kernelsu-next" | "kernelsu-331" | "kernelsu-332" |
"sukisu-nova"}`), is checked for structure and hashes, and is deleted after
the run.

**Supported builds** lists the signed index, marks verified, untested and
current builds, and falls back to the running build offline; tap a row to copy
its id.

**Dark mode** and the update check are on Tools. The check runs at most every
12 hours while online and installs a newer release through root or the app's
shell without a dialog.

### Root behaviour

Four switches on Tools decide what a run does beyond planting:

- **Disable modules** writes the `disable` file KernelSU skips into every
  module before `late-load`, from the ksu domain too; a soft reboot applies it.
- **Soft reboot after root** runs `ksud soft-reboot` 8 s after `done`, so the
  run is recorded first.
- **Auto root after reboot** reruns the exploit after a real reboot, never a
  soft one, and switches off rather than loop when a boot finds a run still
  pending. The notification follows the stages, and `su -c id` is polled for
  90 s; a miss leaves the switch on and the run marked unverified.
- **Force the DirtyFrag fallback** makes Run take the fallback before payload
  resolution. It is greyed out on 6.1 kernels, where DirtyFrag does not work.

### Adb shell

After the first successful run the app makes adbd listen on port 2071 with its
own key in `/data/misc/adb/adb_keys`; `persist.adb.tcp.port` keeps it across
reboots. Staging, planting, the live log and every root command use that shell,
with Shizuku only as the fallback. Tapping the transport chip re-probes the
port.

Progress and results arrive as notifications, so the app asks for the
permission on first open; a shell grants it at boot with `pm grant`.

## Process lifetime

The exploit is detached from the shell that planted it and survives closing the
app, restarting or stopping Shizuku, or force-stopping the app. It is still
killable by `SIGKILL`, root, LMKD, or reboot. Because a killed parked run would panic the kernel, after `done`
the app clears `panic_on_oops` and sets `oom_score_adj` to `-1000`. There is no
kill button: reboot is the only safe cleanup, and each boot allows one plant.

A successful plant parks because the fake pipe page it installed must stay
mapped.

## Reporting bugs

If a run fails or the app misbehaves, export diagnostics first. Open
**Tools**, tap **Export diagnostics**, and keep the file it creates. Then open
an issue and state the problem clearly, including the device model, firmware
build, and the diagnostics file.

Attach the exported file to the issue. It contains every log from
`/data/local/tmp/wr` (including live KernelSU logcat and dmesg captures made
before the module loads) plus runtime state and the app session log. For an
opt-in v3.3.1/v3.3.2/SukiSU-Nova run, export diagnostics before rebooting if
the phone is still responsive.

## Porting

`tools/port_firmware.py` extracts offsets and metadata from a Samsung firmware
(`.tar.md5`, `boot.img`, `boot.img.lz4`, or raw ARM64 `Image`):

```sh
tools/port_firmware.sh AP_*.tar.md5
```

It needs `python3`, `nm`, `vmlinux-to-elf`, and `lz4`/`zstd`. Output goes to
`port-out/<BUILD>/`, with `offsets.h` for the build and `profile.json` for the
payload directory. Copy `profile.json` into `payloads/<BUILD>/` so the packer
can find the build, then build from the generated header:

```sh
PROFILE=port-out/<BUILD>/offsets.h BUILD=<BUILD> ./exploit/build.sh
```

Use `--verified` only after a run succeeds on that firmware. A build without a
`profile.json` or a matching `ksud` helper is not supported. Get the build id
with `adb shell getprop ro.build.version.incremental`.

`MEMSTART_PAGE` defaults to `0x80000` and is not derivable from firmware. Use
`--memstart-page` if the board reports a different `memstart_addr`.

## Fallback root

When a firmware has no payload and the kernel is not 6.1, the app offers the
DirtyFrag path (CVE-2026-43284) instead; **Force the DirtyFrag fallback** on
Tools makes that path win even when a payload is available, and does not apply
on 6.1, where the chain does not work.

## Warning

This is a kernel exploit. A failed plant can leave stale timerqueue state and
panic the device. A panic is harmless: the kernel oopses, the device restarts,
and nothing is written to storage on the way down. Run it only on a device you
own and can recover with a hard reboot (Power + Volume Down, about 10 s).

## Fork notes

This fork points payload downloads, update checks and build metadata at
`itselinachan/time-my-galaxy` and signs its `payloads` release with a fork-owned
RSA certificate. The default legacy KernelSU provider remains the
Samsung-patched v3.2.5 build: a test upgrade to upstream tiann/KernelSU v3.3.2
hard-froze the device during late-load because the stock v3.3.2 LKM lacks
Samsung KDP/RKP/DEFEX and no-patch-text support. That attempt is preserved on
the `attempt/ksu-v3.3.2` branch. Experimental, opt-in providers for patched
KernelSU v3.3.1, patched KernelSU v3.3.2 (with its own Samsung-safe
`--ephemeral` late-load mode) and SukiSU-Nova v3.0.0 are available for
`6.1.162-android14-11` payloads; v1.7.11 also makes the wroot marker trace
fault reliably and falls back to the legacy KRW route if the pipe bootstrap
misses. Provenance, verification and rollback details are in
[KERNELSU_UPGRADE.md](KERNELSU_UPGRADE.md).

## License

GPL-2.0-only, the same license as the Linux kernel. See `LICENSE`.
