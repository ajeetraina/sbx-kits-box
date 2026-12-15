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

Box Mount v0.9.2 authenticates from `~/.box-mount/box-config.json` and accepts
**only** `auth_type` **`oauth`** or **`jwt`** — a bare developer token or
Client-Credentials-Grant (CCG) creds are **not** supported. The credential lives
on disk in the sandbox (box-mount signs/refreshes itself; see the `sbx secret`
note below for why the proxy can't inject it).

**Verified end-to-end (OAuth):** in the sandbox run `box-mount config` → choose
`1` (oauth) → enter the app's Client ID + Secret → complete the browser sign-in →
paste the `code`. That writes `box-config.json` + `credentials.json` (with a real
refresh token). Then `box-mount mount ~/box 0` mounts the account and **both reads
and writes sync** (writes require `upload.app.box.com` in the allow-list — see
[Network allowlist](#network-allowlist)). JWT works too — point `box-config.json`
at a staged JWT key JSON. See [`box-mount-context.md`](box-mount-context.md) for
the agent-facing usage.

### Storing the Box secret on the host (`sbx secret`)

Store a Box token in the host keychain with the sbx CLI:

```bash
sbx secret set -g box          # prompts for the value (global, all sandboxes)
# or:  sbx secret set -g box -t "$(op read -n 'op://Vault/Box/token')"
sbx secret ls                  # confirm: service "box" (stored)
```

> **Heads-up — the stored `box` secret is not consumed by v0.9.2 yet.** sbx only
> presents a secret by rewriting **outbound request headers**; it never places
> the value on disk in the sandbox. box-mount v0.9.2 reads credentials from a
> **local file** and refreshes OAuth tokens itself via `POST /oauth2/token`
> (client credentials in the request body), so a proxy-injected `Authorization`
> header can't satisfy it. The v2 flow worked only because box-mount **v0.4.0**
> read `BOX_ACCESS_TOKEN` and forwarded a bearer the proxy owned, with no refresh.
> So for now, store the secret if you like, but authenticate on disk (above).

> **Follow-up — hands-off credential injection.** The only sbx-native, secret-safe
> route for v0.9.2 is `credential@1.oauth` (the proxy intercepts Box's
> `/oauth2/token`, serves sentinel tokens, and refreshes host-side). Box uses a
> **confidential-client** refresh (`client_secret` at the token endpoint), so this
> depends on the OAuth credential supporting that — tracked with the sbx team in
> [issue #14](https://github.com/ajeetraina/sbx-kits-box/issues/14).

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

- **runtime** — the running client's Box egress: `api.box.com`,
  `upload.app.box.com` (**uploads — required for writes**), `upload.box.com`
  (legacy), `dl.boxcloud.com`, `*.boxcloud.com`, `client-log.box.com`,
  `*.services.box.net`, `*.realtime.services.box.net`, `*.boxcdn.net`.
- **install** — apt hosts for the FUSE install hook: `dhi.io`, `deb.debian.org`,
  and the Ubuntu mirrors.

> **Writes need `upload.app.box.com`.** box-mount 0.9.2 uploads there (not
> `upload.box.com`); without it, reads work but every write is 403'd by the
> proxy. Verified end-to-end — see [Authentication](#authentication).

If a request is blocked, find the host with `sbx policy log <sandbox>` and add it
to `box-mount.yaml`. Note: sbx `*` matches a single label, so nested realtime
endpoints need their own `*.realtime.services.box.net` entry.
