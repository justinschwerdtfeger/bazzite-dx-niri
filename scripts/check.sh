#!/usr/bin/bash
set -euo pipefail
source ./versions.env

if command -v shellcheck >/dev/null 2>&1; then
  shellcheck -x versions.env build_files/*.sh scripts/*.sh system_files/usr/libexec/*
elif [[ -n ${CI:-} ]]; then
  echo "shellcheck is required in CI" >&2
  exit 1
else
  echo "Skipping shellcheck (not installed locally)" >&2
fi

cmp cosign.pub system_files/etc/pki/containers/bazzite-dx-niri.pub
openssl pkey -pubin -in cosign.pub -noout -pubcheck
[[ $BIB_IMAGE =~ ^ghcr\.io/osbuild/bootc-image-builder@sha256:[a-f0-9]{64}$ ]]
grep -Fxq "ARG FEDORA_VERSION=$FEDORA_VERSION" Containerfile

jq -n '{transports: {docker: {}}}' |
  jq -e --arg registry "$REGISTRY" --arg prefix "$IMAGE_PREFIX" -f build_files/policy.jq >/dev/null

python3 - <<'PY'
import json, tomllib, xml.etree.ElementTree as ET
from pathlib import Path
import yaml

for directory in (Path(".github"), Path("system_files"), Path("disk_config")):
    for path in directory.rglob("*"):
        if path.suffix == ".json":
            json.loads(path.read_text())
        elif path.suffix == ".toml":
            tomllib.loads(path.read_text())
        elif path.suffix in {".yml", ".yaml"}:
            yaml.safe_load(path.read_text())
        elif path.suffix == ".policy":
            ET.parse(path)
print("All config checks passed")
PY
