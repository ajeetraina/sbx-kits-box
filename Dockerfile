# Image carrying the private Box Mount client, built for amd64 and/or arm64.
#
# The Box Mount client (~57 MB unpacked) can't ship in the kit's files/ (4 MB
# injection limit), so it is baked into an image built FROM the stock shell
# sandbox template. The sbx runtime does NOT emulate, so the image arch must
# match the host it runs on. This Dockerfile is arch-agnostic: `buildx` sets
# TARGETARCH (amd64|arm64) per platform, so a single
# `--platform linux/amd64,linux/arm64` build bakes the right tree into each arch.
# `scripts/build-and-load.sh` drives that and loads the result into the sbx
# runtime; `scripts/push-to-dockerhub.sh` publishes it.
#
# v0.9.2 LAYOUT CHANGE: box-mount is no longer a single static binary. The
# tarball unpacks to a directory tree that must stay together — a small launcher
# `box-mount` plus a `bin/` dir holding the sync Engine (streem, Box, _internal/
# PyInstaller bundle). The README is explicit: "It starts the Engine from bin/,
# so keep bin/ beside it." So we install the whole tree under /opt/box-mount and
# symlink the launcher onto PATH; the launcher resolves its own real path and
# finds bin/ next to it.
#
# Stage the private tree first (git-ignored, obtain from Box) — the extracted
# tarball contents land directly here:
#   box-mount/linux/amd64/{box-mount,bin/,README.md}   (linux/amd64)
#   box-mount/linux/arm64/{box-mount,bin/,README.md}   (linux/arm64)

ARG BASE=docker/sandbox-templates:shell-docker
FROM ${BASE}

# FUSE 3 (libfuse3 >= 3.10) is required at runtime — box-mount mounts the Box
# folder over FUSE. The stock shell template does not ship it. Install as root,
# then restore the template's non-root user. /dev/fuse itself must be provided
# by the sbx runtime at sandbox creation.
USER root
RUN apt-get update \
 && apt-get install -y --no-install-recommends fuse3 \
 && rm -rf /var/lib/apt/lists/*

# TARGETARCH is amd64 or arm64 (set automatically per platform by buildx).
# Selecting the tree by ${TARGETARCH} lets one build serve both arches. COPY
# --chown sets root:root at copy time (the template's non-root user can't write
# /opt at RUN time). The launcher is installed on PATH under both `box-mount` and
# an `agent-mount` alias so the older CLI surface keeps working.
ARG TARGETARCH
COPY --chown=root:root box-mount/linux/${TARGETARCH}/ /opt/box-mount/
RUN chmod 0755 /opt/box-mount/box-mount /opt/box-mount/bin/Box /opt/box-mount/bin/streem \
 && ln -sf /opt/box-mount/box-mount /usr/local/bin/box-mount \
 && ln -sf /opt/box-mount/box-mount /usr/local/bin/agent-mount

USER agent
