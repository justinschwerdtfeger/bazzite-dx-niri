ARG FEDORA_VERSION=45
ARG VARIANT=gnome
FROM ghcr.io/ublue-os/bazzite-dx-gnome:stable-${FEDORA_VERSION} AS base-gnome
FROM ghcr.io/ublue-os/bazzite-dx-nvidia-gnome:stable-${FEDORA_VERSION} AS base-gnome-nvidia
FROM ghcr.io/ublue-os/bazzite-dx:stable-${FEDORA_VERSION} AS base-kde
FROM ghcr.io/ublue-os/bazzite-dx-nvidia:stable-${FEDORA_VERSION} AS base-kde-nvidia

FROM base-${VARIANT} AS final
ARG VARIANT
LABEL io.github.justinschwerdtfeger.variant="${VARIANT}" containers.bootc="1"
COPY versions.env /ctx/versions.env
COPY build_files /ctx/build_files
COPY system_files /
ARG PACKAGE_REFRESH=local
RUN --mount=type=cache,dst=/var/cache,sharing=locked \
    --mount=type=cache,dst=/var/log,sharing=locked \
    --mount=type=tmpfs,dst=/tmp \
    test -n "$PACKAGE_REFRESH" && bash /ctx/build_files/build.sh && \
    rm -rf /ctx && bootc container lint
