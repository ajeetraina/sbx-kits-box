# sbx-kits-box — Box Mount kit (private)

A [Docker Sandboxes](https://docs.docker.com/ai/sandboxes/) **Kit v3 mixin** that
brings Box's **Box Mount** client (v0.9.2) into a sandbox. Layer it onto a shell
or agent workload and the `box-mount` CLI (with an `agent-mount` alias) is on
PATH: mount a Box folder into the sandbox and keep it in two-way sync over FUSE.

> **Private preview.** The Box Mount client is a Box private-preview artifact and
> is **git-ignored** — never committed here. This public repo ships only the kit
> (descriptor, overlay recipe, agent context, publish script). Obtain the client
> from Box and stage it locally before building.

## Layout

```
sbx-kits-box/
├── box-mount.yaml          # v3 descriptor (fuse@1, network-policy, lifecycle install hook, agent-context)
├── box-mount.dockerfile    # overlay recipe that BAKES the Box Mount client into the mixin
├── box-mount-context.md    # agent instructions
├── scripts/push-kits-v3.sh # build + push the kit (one OCI image)
└── bin/linux/<arch>/...    # PRIVATE Box Mount tree — git-ignored, staged locally
```

## Prerequisites

- The [`sbx` CLI](https://docs.docker.com/ai/sandboxes/install/) and Docker with `buildx`.
- A v3 workload to layer onto (e.g. the built-in `shell`, or any `docker/sbx-kit-*`).
  FUSE 3 is installed by the kit's own install hook (see [FUSE](#fuse)); you do
  **not** need a custom base.
- To actually **mount**: a Box app and `~/.box-mount/box-config.json`
  (see [Authentication](#authentication)).
- The Box Mount tarball from Box, for each arch you run on.

## Stage the private client

Box Mount v0.9.2 is a launcher plus a `bin/` Engine tree that must stay together.
Extract the tarball straight into the build context (`bin/` is git-ignored):

```bash
mkdir -p bin/linux/arm64 bin/linux/amd64
tar -xzf box-mount-0.9.2-linux-aarch64.tar.gz -C bin/linux/arm64   # Apple Silicon
tar -xzf box-mount-0.9.2-linux-x86_64.tar.gz  -C bin/linux/amd64   # Intel
```

Each arch dir then holds `box-mount` (launcher) + `bin/` (Engine). The sbx runtime
does **not** emulate, so stage the arch that matches your host (arm64 on Apple Silicon).

## Build & run locally

Compose the mixin onto a workload and run it — no registry needed:

```bash
sbx run shell --kit ./ .
# inside the sandbox:
box-mount --version      # 0.9.2.0
box-mount status         # {"mount":null} until configured
```

Inspect resolved declarations without starting a sandbox:

```bash
sbx kit inspect ./
```

## FUSE

Box Mount mounts the Box folder over FUSE, so the sandbox needs `fuse3`
(`fusermount3` + `libfuse3`), `/dev/fuse`, and `/etc/mtab`. The kit provisions
all of this itself — nothing to prepare on the base:

- **`fuse@1`** (optional) requests the FUSE grant: `/dev/fuse` exposed and
  `CAP_SYS_ADMIN` kept reachable so the setuid-root `fusermount3` can mount as the
  non-root `agent`. It is `optional` because sbx (as of v0.55) doesn't yet
  implement `fuse@1` and already exposes `/dev/fuse` by default; on a runtime that
  does support it, it becomes the explicit grant.
- A **`lifecycle@1` install hook** runs once at create (as root) and
  `apt-get install`s `fuse3`, then symlinks `/etc/mtab → /proc/self/mounts`. It
  probes first (no-op if `fusermount3` is already present) and fails with an
  actionable message on a base without `apt`.
- The install needs apt egress, granted in the **install phase** of
  `network-policy@1` (`dhi.io` for the default hardened shell base, plus the
  Debian/Ubuntu mirrors). This phase is open only while the hook runs and closes
  before the agent starts.

Verified on the default `shell` base (Docker Hardened Image, Debian 13): the hook
installs `fusermount3 3.17.2`, and an unprivileged FUSE mount by the `agent` user
works end-to-end.

## Authentication

Box Mount v0.9.2 authenticates from `~/.box-mount/box-config.json` — **JWT**
(`{"auth_type":"jwt","jwt_config_path":"..."}`) or **OAuth**
(`{"auth_type":"oauth","client_id":"...","client_secret":"..."}`, tokens in
`credentials.json`). Run `box-mount config` to create it interactively. See
[`box-mount-context.md`](box-mount-context.md) for the agent-facing usage.

> **Follow-up — credential injection.** FUSE is now provisioned by the kit (see
> above). The remaining piece for a hands-off mount is injecting Box credentials:
> staging `~/.box-mount/box-config.json` (and, for JWT, the key JSON) from an
> `sbx secret` via a `lifecycle@1` `files:` entry. Until then, configure auth
> inside the sandbox with `box-mount config`. (The v2 `BOX_ACCESS_TOKEN`
> proxy-Bearer model does not apply — v0.9.2 has no such path.)

## Publish

A v3 kit is an ordinary OCI image (BuildKit reads the `# syntax=docker/sandbox-kit:3`
line). The image **embeds the private client**, so push only to a private repo:

```bash
I_KNOW_THIS_IS_PRIVATE=1 ./scripts/push-kits-v3.sh <namespace>
# build-only (OCI layout for kit-tck):  PUSH=0 ./scripts/push-kits-v3.sh <namespace>
```

Then compose onto a v3 workload: `sbx run docker/sbx-kit-shell:1.0.0 --kit <ns>/sbx-kit-box-mount:0.9.2 .`

## Network allowlist

`network-policy@1` is phase-scoped:

- **runtime** — the running client's Box egress: `api.box.com`, `upload.box.com`,
  `dl.boxcloud.com`, `*.boxcloud.com`, `*.services.box.net`,
  `*.realtime.services.box.net`, `*.boxcdn.net`.
- **install** — apt hosts for the FUSE install hook: `dhi.io`, `deb.debian.org`,
  and the Ubuntu mirrors.

If a request is blocked, find the host with `sbx policy log <sandbox>` and add it
to `box-mount.yaml`. Note: sbx `*` matches a single label, so nested realtime
endpoints need their own `*.realtime.services.box.net` entry.
