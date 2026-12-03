#!/usr/bin/env sh
set -e
APP=gomplate
MIRROR=https://github.com/hairyhenderson/gomplate/releases/download
DIR=$(mktemp -d)
trap 'rm -rf "$DIR"' EXIT INT TERM

fail() {
    echo "dl-checksums.sh: $*" >&2
    exit 1
}

dl() {
    local ver="$1"
    local lchecksums="$2"
    local os="$3"
    local arch="$4"
    local dotexe="${5:-}"
    local platform="${os}-${arch}"
    local rfile="${APP}_${platform}${dotexe}"
    local url="$MIRROR/v$ver/$rfile"
    local sum
    # match the exact file name (not e.g. <file>.spdx.json or a bin/ prefixed path)
    sum=$(awk -v f="$rfile" '{ n = $2; sub(/^\*/, "", n); sub(/^.*\//, "", n); if (n == f) print $1 }' "$lchecksums")
    if ! printf '%s\n' "$sum" | grep -Eq '^[0-9a-f]{64}$'; then
        fail "no valid sha256 for $rfile in checksums-v${ver}_sha256.txt (got '$sum')"
    fi
    printf "    # %s\n" "$url"
    printf "    %s: sha256:%s\n" "$platform" "$sum"
}

dl_ver() {
    local ver="$1"

    # https://github.com/hairyhenderson/gomplate/releases/download/v3.11.3/checksums-v3.11.3_sha256.txt
    local url="$MIRROR/v$ver/checksums-v${ver}_sha256.txt"

    local lchecksums="$DIR/gomplate-${ver}-checksums.txt"
    curl -fsSL --proto '=https' --tlsv1.2 -o "$lchecksums" "$url" \
        || fail "unable to download $url"

    printf "  # %s\n" "$url"
    printf "  '%s':\n" "$ver"
    dl "$ver" "$lchecksums" freebsd amd64
    dl "$ver" "$lchecksums" linux amd64
    dl "$ver" "$lchecksums" linux 386
    dl "$ver" "$lchecksums" linux armv6
    dl "$ver" "$lchecksums" linux armv7
    dl "$ver" "$lchecksums" linux arm64
    dl "$ver" "$lchecksums" darwin amd64
    dl "$ver" "$lchecksums" darwin arm64
    dl "$ver" "$lchecksums" solaris amd64
    dl "$ver" "$lchecksums" windows amd64 .exe
    dl "$ver" "$lchecksums" windows 386 .exe
}

for v in "${@:-5.3.1}"; do
    dl_ver "$v"
done
