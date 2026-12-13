#!/usr/bin/bash
set -euo pipefail
source scripts/release.sh
variant=$1
kind=$2
repo=$(image_for "$variant")
case "$kind" in
  anaconda-iso) config="disk_config/iso-$variant.toml"; ext=iso ;;
  qcow2) config=disk_config/disk.toml; ext=qcow2 ;;
  *) echo "Unsupported disk type: $kind" >&2; exit 1 ;;
esac

digest=$(resolve_digest "$repo" stable "${SOURCE_DIGEST:-}")
source_ref="$repo@$digest"
auth_env=()
if [[ -n ${REGISTRY_AUTH_FILE:-} ]]; then
  auth_env=(env "REGISTRY_AUTH_FILE=$REGISTRY_AUTH_FILE")
fi
sudo "${auth_env[@]}" podman pull "$source_ref"
[[ $(sudo podman image inspect --format '{{.Digest}}' "$source_ref") == "$digest" ]]
verify_digest "$repo" "$digest"

out="$PWD/output/$variant/$kind"
mkdir -p "$(dirname "$out")"
mkdir "$out"
args=(build "$source_ref" --type "$kind" --config /config.toml --output /output
      --use-librepo --rootfs=btrfs --chown "$(id -u):$(id -g)")
if [[ $kind == anaconda-iso ]]; then
  fedora=https://dl.fedoraproject.org/pub/fedora/linux
  args+=("--force-repo=$fedora/releases/$FEDORA_VERSION/Everything/x86_64/os/"
         "--force-repo=$fedora/updates/$FEDORA_VERSION/Everything/x86_64/")
fi
sudo podman run --rm --privileged --security-opt label=type:unconfined_t \
  -v /var/lib/containers/storage:/var/lib/containers/storage \
  -v "$out:/output" -v "$PWD/$config:/config.toml:ro" "$BIB_IMAGE" "${args[@]}"

cd "$out"
mapfile -d '' -t artifacts < <(find . -type f -name "*.$ext" -print0)
(( ${#artifacts[@]} == 1 ))
test -s "${artifacts[0]}"
printf '%s\n' "$source_ref" > source-image.txt
sha256sum "${artifacts[0]}" source-image.txt > SHA256SUMS
sha256sum --check SHA256SUMS
