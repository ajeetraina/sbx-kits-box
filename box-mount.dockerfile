# syntax=docker/dockerfile:1
#
# Box Mount (two-way folder sync) overlay recipe — carries the private Box Mount
# client. This is a Kit v3 mixin overlay: the final stage is `FROM scratch`, so
# the composed workload keeps its own entrypoint/user and gains the box-mount CLI.
#
# v0.9.2 LAYOUT: box-mount is NOT a single binary. The tarball unpacks to a tree
# that must stay together — a launcher `box-mount` plus a `bin/` dir holding the
# sync Engine (streem, Box, _internal/ PyInstaller bundle). The launcher locates
# the Engine via its OWN invocation path (dirname of argv[0]), NOT by resolving
# symlinks — a symlink on PATH makes it look for bin/ beside the symlink and fail.
# So we install the whole tree under /opt/box-mount and put small WRAPPER scripts
# on PATH that `exec /opt/box-mount/box-mount` (argv[0] then has /opt/box-mount as
# its dir, where bin/ lives). An `agent-mount` wrapper keeps the older CLI name.
#
# A `FROM scratch` overlay has no shell, so it cannot `RUN`. A tiny builder stage
# lays out the tree + wrappers; the scratch stage copies the result. The builder
# layers do not ship — only the final scratch COPYs do.
#
# The box-mount tree is private/confidential (Box preview) and git-ignored —
# extract the Box tarball into the kit's build context before building:
#   bin/linux/amd64/{box-mount,bin/}   (linux/amd64)
#   bin/linux/arm64/{box-mount,bin/}   (linux/arm64)
# TARGETARCH (amd64|arm64) is set per platform by buildx, so one
# `--platform linux/amd64,linux/arm64` build bakes the right tree into each arch.

FROM busybox AS layout
ARG TARGETARCH
COPY bin/linux/${TARGETARCH}/ /opt/box-mount/
RUN chmod 0755 /opt/box-mount/box-mount /opt/box-mount/bin/Box /opt/box-mount/bin/streem \
 && mkdir -p /usr/local/bin \
 && printf '#!/bin/sh\nexec /opt/box-mount/box-mount "$@"\n' > /usr/local/bin/box-mount \
 && cp /usr/local/bin/box-mount /usr/local/bin/agent-mount \
 && chmod 0755 /usr/local/bin/box-mount /usr/local/bin/agent-mount

# The overlay. Files land owned root:root (0/0), which the v3 overlay-ownership
# audit requires (every owner must be 0/0 or 1000/1000).
FROM scratch
COPY --from=layout --chown=root:root /opt/box-mount /opt/box-mount
COPY --from=layout --chown=root:root /usr/local/bin/box-mount /usr/local/bin/box-mount
COPY --from=layout --chown=root:root /usr/local/bin/agent-mount /usr/local/bin/agent-mount
