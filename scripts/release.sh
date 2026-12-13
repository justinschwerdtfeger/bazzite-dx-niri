#!/usr/bin/bash
# Shared release helpers. Callers run with errexit and pipefail.
source ./versions.env

image_for() {
  case "$1" in
    gnome|gnome-nvidia|kde|kde-nvidia) echo "$REGISTRY/$IMAGE_PREFIX-$1" ;;
    *) echo "Invalid variant: $1" >&2; return 1 ;;
  esac
}

resolve_digest() {
  local digest=${3:-}
  if [[ -z $digest ]]; then
    digest=$(skopeo inspect --no-tags --format '{{.Digest}}' "docker://$1:$2") || return 1
  fi
  [[ $digest =~ ^sha256:[0-9a-f]{64}$ ]] || { echo "Invalid digest" >&2; return 1; }
  echo "$digest"
}

verify_digest() {
  cosign verify --key cosign.pub "$1@$2"
  cosign verify --new-bundle-format=false --key cosign.pub "$1@$2"
}

promote() {
  local repo=$1 digest=$2 channel=$3 tag
  for tag in "$channel.$(date -u +%Y%m%d)" "$channel"; do
    skopeo copy --preserve-digests "docker://$repo@$digest" "docker://$repo:$tag"
    [[ $(resolve_digest "$repo" "$tag") == "$digest" ]]
  done
  verify_digest "$repo" "$digest"
  echo "$repo:$channel -> $digest"
}
