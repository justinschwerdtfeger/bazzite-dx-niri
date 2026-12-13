#!/usr/bin/bash
# Run inside the built image without network access.
set -euo pipefail
bootc container lint
rpm -q dms dms-cli >/dev/null
command -v dms >/dev/null
test -L /opt && test "$(readlink -f /opt)" = /var/opt
test -s /usr/share/bazzite-dx-niri/flatpaks.txt
test "$(cat /usr/share/bazzite-dx-niri/image)" = "$1/$2-$3"
jq -e --arg registry "$1" --arg prefix "$2" '
  .transports.docker as $d |
  ($d | has($registry) | not) and
  all(["gnome","gnome-nvidia","kde","kde-nvidia"][];
    $d["\($registry)/\($prefix)-\(.)"][0].keyPath == "/etc/pki/containers/bazzite-dx-niri.pub")
' /etc/containers/policy.json >/dev/null

export XDG_CONFIG_HOME
XDG_CONFIG_HOME=$(mktemp -d)
trap 'rm -rf -- "$XDG_CONFIG_HOME"' EXIT
/usr/libexec/dux-niri-setup
niri validate --config "$XDG_CONFIG_HOME/niri/config.kdl"
