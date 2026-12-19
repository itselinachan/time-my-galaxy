#!/usr/bin/env bash
# Verify the KernelSU components bundled by this fork before any build or
# payload pack runs.
#
# The legacy helpers are the original Samsung-patched v3.2.5 builds (not
# upstream tiann v3.3.2: the stock v3.3.2 LKM hard-locks Samsung devices on
# late-load). The opt-in ksud-331-* helper is a self-built v3.3.1 Samsung
# KDP/RKP/DEFEX/no-patch-text build; see tools/ksu-331/README.md. The opt-in
# ksud-332-* helper is a self-built v3.3.2 Samsung KDP/RKP/DEFEX/no-patch-text
# build with its own ephemeral late-load mode; see tools/ksu-332/README.md. The
# opt-in ksud-nova-* helper is a self-built SukiSU-Nova v3.0.0 Samsung
# KDP/RKP/DEFEX/no-patch-text build; see tools/sukisu-nova/README.md.
set -euo pipefail

cd "$(dirname "$0")/.."

NEXT_KSUD_SHA256="679504dd4e104dc1a296ed4ec795b5a5f3e808c2bd345a7ecfa201b40f1dca1d"
KSU331_KSUD_SHA256="f1c316357648e4439e3323c62aa6795c30297075fa5bc25115ab21dfb1a3ba3e"
KSU332_KSUD_SHA256="83a489bf205ed18087eaece8a9e1a226cbc795fc9cf281bbbd5eb697e775ad0e"
SUKISU_KSUD_SHA256="ac398947ffa0d353b96254238d46e1ace312fc02e807d16d22043b9a746444ac"
MANAGER_SHA256="1417081413bf7ab1de8e440ecbcb62685037c8f28f048f0f8b79e305b31ab916"
MANAGER_BYTES="9083665"

declare -A LEGACY=(
    ["payloads/ksud-5.15.197-android13-8-34343818-abS911BXXUAGZIF"]="3487bde89b33043bd6aa09db68d21a6375aaa126e131fda53b6f6318327b0081"
    ["payloads/ksud-6.1.128-android14-11-32532371-abX210XXSCEZEB"]="2678c3ec03e898a098678f8b4d254d8e10f19481c20e8d3896fd92630b7a37bb"
    ["payloads/ksud-6.1.138-android14-11"]="5cd19258692d87743a92078b25b40974d07e30a4f7e7dbeb10777ae039db7c7c"
    ["payloads/ksud-6.1.145-android14-11-abX236BXXS7BZI3"]="04823cfcb16a7dd1fecd311a89528903e2cc6eae186463eee3a2e92c27ababd9"
    ["payloads/ksud-6.1.157-android14-11"]="cad53d0ddea50299afd169614cedb05f81ecad51d8278b0f37579495b34b7a8e"
    ["payloads/ksud-6.1.162-android14-11"]="5cd19258692d87743a92078b25b40974d07e30a4f7e7dbeb10777ae039db7c7c"
    ["payloads/ksud-6.1.162-android14-11-abX236BXXU7CZK7"]="5cd19258692d87743a92078b25b40974d07e30a4f7e7dbeb10777ae039db7c7c"
    ["payloads/ksud-6.6.127-android15-8-abA566BXXSFDZK1-4k"]="df8f96264b23f3cb493ff5e765ae737ca654acdbb68c748a486062a6da640512"
)

mapfile -t found < <(find payloads -maxdepth 1 -type f -name 'ksud-*' \
    ! -name 'ksud-next-*' ! -name 'ksud-331-*' ! -name 'ksud-332-*' \
    ! -name 'ksud-nova-*' | sort)
if [ "${#found[@]}" -ne "${#LEGACY[@]}" ]; then
    echo "expected ${#LEGACY[@]} legacy ksud helpers, found ${#found[@]}" >&2
    exit 1
fi

for helper in "${found[@]}"; do
    expected="${LEGACY[$helper]:-}"
    if [ -z "$expected" ]; then
        echo "unexpected legacy helper: $helper" >&2
        exit 1
    fi
    printf '%s  %s\n' "$expected" "$helper" | sha256sum -c -
done

# The 6.1 helpers are the custom Samsung KernelSU 3.2.5 build that accepts
# --ephemeral to skip /data/adb staging under DEFEX.
for helper in payloads/ksud-6.1.*; do
    grep -aq 'ephemeral' "$helper"
    grep -aq '3\.2\.5' "$helper"
done

mapfile -t next_helpers < <(find payloads -maxdepth 1 -type f -name 'ksud-next-*' | sort)
if [ "${#next_helpers[@]}" -eq 0 ]; then
    echo "no payloads/ksud-next-* helpers found" >&2
    exit 1
fi
for helper in "${next_helpers[@]}"; do
    printf '%s  %s\n' "$NEXT_KSUD_SHA256" "$helper" | sha256sum -c -
    grep -aq '3\.4\.2 (uapi: 5)' "$helper"
done

# Experimental v3.3.1 Samsung KDP helper. It embeds our KDP/RKP/DEFEX LKM,
# uses official v3.3.1 UAPI 5 and rejects the legacy --ephemeral flag.
mapfile -t ksu331_helpers < <(find payloads -maxdepth 1 -type f -name 'ksud-331-*' | sort)
if [ "${#ksu331_helpers[@]}" -eq 0 ]; then
    echo "no payloads/ksud-331-* helpers found" >&2
    exit 1
fi
for helper in "${ksu331_helpers[@]}"; do
    printf '%s  %s\n' "$KSU331_KSUD_SHA256" "$helper" | sha256sum -c -
    grep -aq '3\.3\.1 (uapi: 5)' "$helper"
    grep -aq 'allow-shell' "$helper"
    if grep -aq 'ephemeral' "$helper"; then
        echo "$helper unexpectedly contains --ephemeral" >&2
        exit 1
    fi
done

# Experimental v3.3.2 Samsung KDP helper. It embeds our KDP/RKP/DEFEX LKM,
# uses official v3.3.2 UAPI 7 and accepts --ephemeral for the wroot late-load.
mapfile -t ksu332_helpers < <(find payloads -maxdepth 1 -type f -name 'ksud-332-*' | sort)
if [ "${#ksu332_helpers[@]}" -eq 0 ]; then
    echo "no payloads/ksud-332-* helpers found" >&2
    exit 1
fi
for helper in "${ksu332_helpers[@]}"; do
    printf '%s  %s\n' "$KSU332_KSUD_SHA256" "$helper" | sha256sum -c -
    grep -aq '3\.3\.2 (uapi: 7)' "$helper"
    grep -aq 'allow-shell' "$helper"
    grep -aq 'ephemeral' "$helper"
    grep -aq '/data/local/tmp/.ksud-stage' "$helper"
done

# Experimental SukiSU-Nova v3.0.0 Samsung KDP helper. It embeds our KDP/RKP/
# DEFEX LKM, uses official v3.0.0 UAPI 6 and has no legacy --ephemeral flag.
mapfile -t nova_helpers < <(find payloads -maxdepth 1 -type f -name 'ksud-nova-*' | sort)
if [ "${#nova_helpers[@]}" -eq 0 ]; then
    echo "no payloads/ksud-nova-* helpers found" >&2
    exit 1
fi
for helper in "${nova_helpers[@]}"; do
    printf '%s  %s\n' "$SUKISU_KSUD_SHA256" "$helper" | sha256sum -c -
    grep -aq '3\.0\.0 (uapi: 6)' "$helper"
    grep -aq 'allow-shell' "$helper"
    grep -aq 'soft-reboot' "$helper"
    grep -aq 'com.sukisu.nova' "$helper"
    if grep -aq 'ephemeral' "$helper"; then
        echo "$helper unexpectedly contains --ephemeral" >&2
        exit 1
    fi
done

provider="app/src/main/java/dev/lukag/timemygalaxy/Provider.java"
grep -q '32525L, "v3.2.5", "3.2.5"' "$provider"
grep -q '"--ephemeral --allow-shell"' "$provider"
grep -q '"KernelSU_v3.2.5_32525-release.apk"' "$provider"
grep -q '"1417081413bf7ab1de8e440ecbcb62685037c8f28f048f0f8b79e305b31ab916"' "$provider"
grep -q '9_083_665L' "$provider"
grep -q 'https://github.com/tiann/KernelSU/releases/download/v3.2.5/' "$provider"
grep -q '32680L, "v3.3.1", "3.3.1"' "$provider"
grep -q '"ksud-331"' "$provider"
grep -q '"b4a059ace71de2fa65cc7f12b1c58d55fc23ab25e057ee4230ce779742abe450"' "$provider"
grep -q '13_637_206L' "$provider"
grep -q '32767L, "v3.3.2", "3.3.2"' "$provider"
grep -q '"ksud-332", "--ephemeral --allow-shell"' "$provider"
grep -q '"KernelSU_v3.3.2_32767-release.apk"' "$provider"
grep -q '"6ec8cf9be90b88328e9298702b43be42c1d12f8843c34dddf8de6bee38115790"' "$provider"
grep -q '14_877_611L' "$provider"
grep -q 'https://github.com/tiann/KernelSU/releases/download/v3.3.2/' "$provider"
grep -q '35000L, "v3.0.0", "3.0.0"' "$provider"
grep -q '"ksud-nova"' "$provider"
grep -q '"com.sukisu.nova"' "$provider"
grep -q '"1202adb835a64d8b3df703da7884a2966f8728c131cffb29fb5f48d31d81ac85"' "$provider"
grep -q '12_016_450L' "$provider"
grep -q 'SukiSU_Nova_v3.0.0_35000-arm64-v8a-release.apk' "$provider"
grep -q 'https://github.com/SukiSU-Nova/SukiSU-Nova/releases/download/v3.0.0/' "$provider"
grep -q 'Provider.KSU332' app/src/main/java/dev/lukag/timemygalaxy/ManagerPin.java
grep -q 'Provider.KSU332_ID' app/src/main/java/dev/lukag/timemygalaxy/PayloadChannel.java
grep -q 'Provider.KSU332' app/src/main/java/dev/lukag/timemygalaxy/CustomPayload.java
grep -q 'provider332Switch' app/src/main/res/layout/page_tools.xml
grep -q 'Provider.SUKISU' app/src/main/java/dev/lukag/timemygalaxy/ManagerPin.java
grep -q 'Provider.SUKISU_ID' app/src/main/java/dev/lukag/timemygalaxy/PayloadChannel.java
grep -q 'Provider.SUKISU' app/src/main/java/dev/lukag/timemygalaxy/CustomPayload.java

# Legacy late-load keeps --ephemeral for Samsung DEFEX; Next does not take it.
grep -qF 'LARGS=\"--ephemeral --allow-shell\"' exploit/src/wroot_stage.c
grep -qF 'LARGS=\"--allow-shell\"' exploit/src/wroot_stage.c
grep -qF 'kernelsu-331) PKG=' exploit/src/wroot_stage.c
grep -qF 'kernelsu-332) PKG=" WR_PKG "; LARGS=\"--ephemeral --allow-shell\"' exploit/src/wroot_stage.c
grep -qF 'sukisu-nova) PKG=' exploit/src/wroot_stage.c
grep -qF 'WR_NOVA_PKG' exploit/src/wroot_stage.c
grep -qF 'late-load --ephemeral --allow-shell' exploit/src/wr_timerfd.c

# Expect the helper to wait out the 35s late-load stage deadline and keep
# diagnostics from before the module loads.
grep -qF 'for (int i = 0; i < 1200; i++)' exploit/src/wroot_stage.c
grep -qF 'ksu_logcat.txt' exploit/src/wroot_stage.c
grep -qF 'ksu_kmsg_live.txt' exploit/src/wroot_stage.c
grep -qF "KernelSU:V" exploit/src/wroot_stage.c
grep -qF 'ksu_kmsg_live.txt' app/src/main/java/dev/lukag/timemygalaxy/Diagnostics.java
grep -qF "logcat -d -b all -v threadtime -s 'KernelSU:V'" app/src/main/java/dev/lukag/timemygalaxy/Diagnostics.java

# v1.7.11: fresh marker mapping per trace window and automatic KRW fallback.
grep -qF 'wr_mark_reset' exploit/src/wroot_stage.c
grep -qF 'pipe bootstrap missed; trying the legacy krw route' exploit/src/wr_timerfd.c
grep -qF 'TK_NO_KRW_FALLBACK' exploit/src/wr_timerfd.c

# The fork's certificate signs the payload channel and must be X.509 RSA.
cert="app/src/main/res/raw/payload_signing.pem"
openssl x509 -in "$cert" -noout -pubkey >/dev/null
if ! grep -q 'BEGIN CERTIFICATE' "$cert"; then
    echo "payload signing certificate is not PEM" >&2
    exit 1
fi

# The app must fetch from this fork, not the original repository.
grep -q 'https://github.com/itselinachan/time-my-galaxy/releases/download/payloads/' \
    app/src/main/java/dev/lukag/timemygalaxy/PayloadChannel.java
grep -q 'https://api.github.com/repos/itselinachan/time-my-galaxy/releases/latest' \
    app/src/main/java/dev/lukag/timemygalaxy/UpdateCheck.java
grep -q 'https://github.com/itselinachan/time-my-galaxy' app/build.gradle

echo "KernelSU component verification passed (${#found[@]} legacy helpers, ${#next_helpers[@]} next helpers, ${#ksu331_helpers[@]} 3.3.1 KDP helpers, ${#ksu332_helpers[@]} 3.3.2 KDP helpers, ${#nova_helpers[@]} SukiSU-Nova KDP helpers)"
