#!/usr/bin/env bash
# Verify the KernelSU components bundled by this fork against the tiann v3.3.2
# release before any build or payload pack runs.
set -euo pipefail

cd "$(dirname "$0")/.."

KSUD_SHA256="6f8bea8ebd31517fa78b0f49855d2eec1505d4bc9891fc1e565d760a3d12833c"
NEXT_KSUD_SHA256="679504dd4e104dc1a296ed4ec795b5a5f3e808c2bd345a7ecfa201b40f1dca1d"
MANAGER_SHA256="6ec8cf9be90b88328e9298702b43be42c1d12f8843c34dddf8de6bee38115790"
MANAGER_BYTES="14877611"

mapfile -t ksuds < <(find payloads -maxdepth 1 -type f -name 'ksud-*' \
    ! -name 'ksud-next-*' | sort)
if [ "${#ksuds[@]}" -eq 0 ]; then
    echo "no payloads/ksud-<release> helpers found" >&2
    exit 1
fi
for helper in "${ksuds[@]}"; do
    printf '%s  %s\n' "$KSUD_SHA256" "$helper" | sha256sum -c -
    grep -aq '3.3.2 (uapi: 7)' "$helper"
    for kmi in android13-5.15_kernelsu.ko android14-6.1_kernelsu.ko \
               android15-6.6_kernelsu.ko; do
        grep -aq "$kmi" "$helper"
    done
done

mapfile -t next_helpers < <(find payloads -maxdepth 1 -type f -name 'ksud-next-*' | sort)
for helper in "${next_helpers[@]}"; do
    printf '%s  %s\n' "$NEXT_KSUD_SHA256" "$helper" | sha256sum -c -
    grep -aq '3.4.2 (uapi: 5)' "$helper"
done

provider="app/src/main/java/dev/lukag/timemygalaxy/Provider.java"
grep -q '32767L, "v3.3.2", "3.3.2"' "$provider"
grep -q '"KernelSU_v3.3.2_32767-release.apk"' "$provider"
grep -q '"6ec8cf9be90b88328e9298702b43be42c1d12f8843c34dddf8de6bee38115790"' "$provider"
grep -q '14_877_611L' "$provider"
grep -q 'https://github.com/tiann/KernelSU/releases/download/v3.3.2/' "$provider"
if grep -Eq '32525|v3\.2\.5|KernelSU_v3\.2\.5' "$provider" \
    app/src/main/res/layout/page_tools.xml; then
    echo "stale KernelSU v3.2.5 reference remains" >&2
    exit 1
fi

# Upstream v3.3.2 removed the old ksud late-load --ephemeral flag.
if grep -Eq 'late-load --ephemeral|LARGS="--ephemeral' \
    exploit/src/wroot_stage.c exploit/src/wr_timerfd.c; then
    echo "stale --ephemeral late-load argument" >&2
    exit 1
fi
grep -q 'LARGS=\\"--allow-shell\\"' exploit/src/wroot_stage.c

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

echo "KernelSU v3.3.2 verification passed (${#ksuds[@]} ksud helper(s), manager sha256 $MANAGER_SHA256, bytes $MANAGER_BYTES)"
