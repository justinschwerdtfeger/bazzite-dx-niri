_default:
    @just --list

# Build a local x86_64 image (gnome, gnome-nvidia, kde, kde-nvidia).
build $variant="gnome":
    #!/usr/bin/bash
    set -euo pipefail
    source scripts/release.sh
    repo=$(image_for "${variant:?}")
    podman build --platform linux/amd64 --pull=newer --build-arg "VARIANT=$variant" \
        --build-arg "FEDORA_VERSION=$FEDORA_VERSION" --build-arg "PACKAGE_REFRESH=$(date -u +%Y%m%d)" \
        --tag "localhost/${repo##*/}:local" .

# Build installation media from a signed published image (requires sudo).
disk $variant="gnome" $kind="anaconda-iso":
    ./scripts/build-disk.sh "$variant" "$kind"

# Check scripts, configuration formats, release metadata, and public keys.
check:
    ./scripts/check.sh
    just --list > /dev/null
    just --justfile system_files/usr/share/ublue-os/just/60-custom.just --list > /dev/null

# Exercise both first-login configurations in temporary directories.
test-niri:
    ./scripts/test-niri.sh
