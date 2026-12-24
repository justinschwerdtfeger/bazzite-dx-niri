#!/usr/bin/bash
set -euo pipefail
cd /ctx
# shellcheck source=versions.env
source ./versions.env
[[ $(uname -m) == x86_64 && $(rpm -E '%fedora') == "$FEDORA_VERSION" ]]

case "$VARIANT" in
  gnome|gnome-nvidia|kde|kde-nvidia) export DESKTOP="${VARIANT%%-*}" ;;
  *) echo "Unsupported variant: $VARIANT" >&2; exit 1 ;;
esac

dnf5 -y config-manager setopt terra.enabled=0 terra-extras.enabled=0 terra-mesa.enabled=0

dnf5 -y copr enable duxlabs/dux-repo
dnf5 -y copr enable duxlabs/dms
dnf5 -y install dms cava dankcalendar dgop danksearch matugen qt6ct-kde quickshell
dnf5 -y copr disable duxlabs/dms
dnf5 -y copr disable duxlabs/dux-repo

dnf5 -y copr enable yalter/niri
dnf5 -y install niri xwayland-satellite
dnf5 -y copr disable yalter/niri

dnf5 -y --refresh install iotop bat ripgrep fd-find neovim tree-sitter-cli \
  accountsservice brightnessctl qt5ct qt6-qtmultimedia wl-clipboard wl-mirror \
  wlsunset xdg-desktop-portal-gtk xdg-desktop-portal-gnome
dnf5 -y group install "c-development"

if [[ $DESKTOP == kde ]]; then
  dnf5 -y install oo7-daemon oo7-portal pam_oo7
fi

rm -f /etc/xdg/autostart/steam.desktop

# Expose Fedora 45 vendor repos to bootc-image-builder's DNF4 solver.
mkdir -p /etc/yum.repos.d
for repo in /usr/share/dnf5/repos.d/*.repo; do
  [[ -f "$repo" ]] || continue
  target="/etc/yum.repos.d/${repo##*/}"
  if [[ ! -e "$target" && ! -L "$target" ]]; then
    cp "$repo" "$target"
  fi
done

jq -e --arg registry "$REGISTRY" --arg prefix "$IMAGE_PREFIX" \
  -f build_files/policy.jq /etc/containers/policy.json > /tmp/policy.json
install -m644 /tmp/policy.json /etc/containers/policy.json

# Keep upstream credits, OS family, and base-image metadata intact.
about=/usr/share/bazzite-updater/KAboutData_OS.json
jq -e --arg variant "$VARIANT" '
  .displayName = ("Bazzite DX + Niri (" + $variant + ")") |
  .shortDescription = "Unofficial Bazzite DX spin with Niri and Dux Shell" |
  .homepage = "https://github.com/justinschwerdtfeger/bazzite-dx-niri" |
  .bugAddress = (.homepage + "/issues")
' "$about" > /tmp/about.json
install -m644 /tmp/about.json "$about"
grep -qx 'ID_LIKE="fedora"' /usr/lib/os-release
jq -e '."base-image-name" | length > 0' /usr/share/ublue-os/image-info.json

# Sync Bazzite's installer Flatpak list at build time and validate each entry.
curl -fsSL --retry 3 --max-time 120 \
  "https://raw.githubusercontent.com/ublue-os/bazzite/main/installer/${DESKTOP}_flatpaks/flatpaks" |
  awk '{sub(/#.*/, ""); gsub(/^[[:space:]]+|[[:space:]]+$/, ""); if ($0 != "" && !seen[$0]++) print}' \
  > /tmp/flatpaks.txt
while IFS= read -r ref; do
  if [[ ! $ref =~ ^((app|runtime)/)?[A-Za-z0-9_-]+(\.[A-Za-z0-9_-]+){2,}(/x86_64/[A-Za-z0-9._-]+)?$ ]]; then
    echo "Invalid Flatpak ref: $ref" >&2
    exit 1
  fi
done < /tmp/flatpaks.txt
install -Dm644 /tmp/flatpaks.txt /usr/share/bazzite-dx-niri/flatpaks.txt
test -s /usr/share/bazzite-dx-niri/flatpaks.txt

printf '%s\n' "$REGISTRY/$IMAGE_PREFIX-$VARIANT" > /usr/share/bazzite-dx-niri/image
systemctl enable bazzite-dx-niri-flatpak-setup.timer
bash build_files/configure-niri.sh
