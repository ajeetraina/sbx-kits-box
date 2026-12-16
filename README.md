# sbx-kits-box: Box Mount kit (private)

A [Docker Sandboxes](https://docs.docker.com/ai/sandboxes/) **Kit v3 mixin** that
brings Box's **Box Mount** client (v0.9.2) into a sandbox. Layer it onto a shell
or agent workload and the `box-mount` CLI (with an `agent-mount` alias) is on
PATH: mount a Box folder into the sandbox and keep it in two-way sync over FUSE.

> **Private preview.** The Box Mount client is a Box private-preview artifact and
> is **git-ignored**, never committed here. This public repo ships only the kit
> (descriptor, overlay recipe, agent context, publish script). Obtain the client
> from Box and stage it locally before building.

## Layout

```
sbx-kits-box/
├── box-mount.yaml          # v3 descriptor (fuse@1, network-policy, lifecycle install hook, agent-context)
├── box-mount.dockerfile    # overlay recipe that BAKES the Box Mount client into the mixin
├── box-mount-context.md    # agent instructions
├── scripts/push-kits-v3.sh # build + push the kit (one OCI image)
└── bin/linux/<arch>/...    # PRIVATE Box Mount tree, git-ignored, staged locally
```

## Prerequisites

- The [`sbx` CLI v0.56.0](https://docs.docker.com/ai/sandboxes/install/) and Docker with `buildx`.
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

Compose the mixin onto a workload and run it (no registry needed):

```bash
sbx run shell --kit "$PWD" .
```

### Result 
```
  info: "shell" now ships as a kit; resolving docker.io/sbx/shell:latest

  KITS
    ✓ /Users/moby/work/sbx-kits-box — cached
        sbx-kit-src:box-mount-f3278f3e1d81

  SANDBOX
    Name:       shell-sbx-kits-box
    Agent:      shell
    Kits:       docker.io/sbx/shell@sha256:0644abf3258111ab8aa5e6378ba149bb987de2216f3649d70f31bd9f1d564acc
                /Users/moby/work/sbx-kits-box
    Workspace:  ~/work/sbx-kits-box (rw)
    Image:      docker.io/sbx/shell@sha256:0644abf3258111ab8aa5e6378ba149bb987de2216f3649d70f31bd9f1d564acc
    CPU:        18
    Memory:     18 GiB

  IMAGE
    ✓ image — ready

  AGENT
      assembling kit image from 2 kits
      loading kit image docker.io/sbx/shell@sha256:0644abf3258111ab8aa5e6378ba149bb987de2216f3649d70f31bd9f1d564acc
      loading kit image /Users/moby/work/sbx-kits-box
    ✓ assembled kit image (7 layers)
      running 2 install commands
        ✓ Derive a stable per-sandbox /etc/machine-id from SANDBOX_ID (kit=shell, user=0, 9ms)
        ✓ Install FUSE 3 (fusermount3 + libfuse3) for box-mount. (kit=sbx-kits-box, user=0, 9.6s)
        view install logs in the sandbox: ls /var/log/sbx-kits

    ✓ Created sandbox shell-sbx-kits-box

    ○ shell — starting in sandbox shell-sbx-kits-box…
        workspace /Users/moby/work/sbx-kits-box



  ⠀⢀⣤⣶⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⠀⠀⣿⣿⣿⣿⣿⣿⣶⣄⠀⣠⣶⣿⣿⣿⣿⣿⣿
  ⢠⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⠀⠀⣿⣿⣿⣿⣿⣿⣿⣿⣷⣿⣿⣿⣿⣿⣿⣿⣿
  ⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⡄⠀⠘⢿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⠏
  ⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣄⠀⠀⠉⠛⠛⠛⢻⣿⣿⣿⡟⠛⠛⠛⠋⠁⠀   Docker Sandbox Kit by DHI
  ⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣶⣤⣤⣤⣤⣼⣿⣿⣿⡇⠀⠀⠀⠀⠀⠀   shell-sbx-kits-box
  ⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⡇⠀⠀⠀⠀⠀⠀   shell 1.1.0
  ⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⡇⠀⠀⠀⠀⠀⠀   box-mount 0.9.2
  ⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⡇⠀⠀⠀⠀⠀⠀
  ⠘⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⡟⠀⠀⠀⠀⠀⠀⠀
  ⠀⠈⠛⠿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⡿⠟⠋⠀⠀⠀⠀⠀⠀⠀⠀

✓ agent@shell-sbx-kits-box:/Users/moby/work/sbx-kits-box$ 
```



### Run inside the sandbox:

```
box-mount --version      # 0.9.2.0
box-mount status         # {"mount":null} until configured
```

Note: The last command shows {"mount":null} which just means nothing's mounted yet because you haven't authenticated. 
Next step is to configure a Box app credential, then mount.

### Configure a Box app credential (`box-mount config`)

`box-mount config` is an interactive prompt. For OAuth you supply your Box app's
**Client ID** and **Client Secret** (a bare developer token is not accepted), then
complete a browser sign-in and paste back the code:

```console
$ box-mount config
Authentication type:
  1. oauth (current)
  2. jwt
Choice [number, name, or ENTER for default]: 1
Client ID: <your Box app's Client ID>
Client secret: <your Box app's Client Secret>
Redirect URI [http://localhost:3000/callback]:        # press ENTER for default
Updated /home/agent/.box-mount/box-config.json
Authenticate with Box now? [y/N]: y

Open this URL in a browser on any machine, sign in, then paste the code from the callback URL.

https://account.box.com/api/oauth2/authorize?client_id=<id>&response_type=code&redirect_uri=http%3A%2F%2Flocalhost%3A3000%2Fcallback

Authorization code from callback URL (press Enter to skip): <paste the code>
```

Open the printed URL in your own browser, sign in, and after the redirect copy the
`code=` value out of the `localhost:3000/callback?...` URL. box-mount writes
`~/.box-mount/box-config.json` + `credentials.json` (with the refresh token) and
refreshes on its own from then on. Then mount:

```bash
box-mount mount ~/box 0     # 0 = account root
box-mount status            # now shows the mount instead of null
ls ~/box                    # reads and writes sync back to Box
```

Pass the kit by a reference whose last path component is a real name — `"$PWD"`
resolves to `…/sbx-kits-box`. A bare `--kit ./` fails on **sbx v0.56+**: sbx
derives the kit's manifest name from the reference, and `./` collapses to the
name `.`, which the stricter v0.56 validation rejects (`invalid name "."`). From
the parent directory, `--kit ./sbx-kits-box <workspace>` works too.

Inspect resolved declarations without starting a sandbox:

```bash
sbx kit inspect "$PWD"
```

## FUSE

Box Mount mounts the Box folder over FUSE, so the sandbox needs `fuse3`
(`fusermount3` + `libfuse3`), `/dev/fuse`, and `/etc/mtab`. The kit provisions
all of this itself; nothing to prepare on the base:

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
  before the agent starts. The hook **tolerates a denied repo**: `apt-get update`
  failures are logged, not fatal, so one unreachable repo no longer aborts the
  install before `fuse3` is even attempted.

Verified on the default `shell` base (Docker Hardened Image, Debian 13): the hook
installs `fusermount3 3.17.2`, box-mount 0.9.2.0 runs (`box-mount status` →
`{"mount":null}`), and an unprivileged FUSE mount by the `agent` user works
end-to-end. No setup on the base — the kit's own install-phase policy makes
`dhi.io` reachable, so this is the default, out-of-the-box experience.

> **⚠️ An org network policy can block the FUSE install on the DHI base.** If
> Docker's **AI Governance** (or any org-level egress policy) is enabled, the org
> allow-list takes precedence over the kit's own and the hardened base's gated
> `dhi.io` apt repo is **denied** (`sbx policy log` shows `dhi.io:80 … default
> deny`). On the **DHI** `shell` base this is fatal for the install, because the
> base ships `+dhi4`-patched `util-linux` libs and Debian's `fuse3` pins its
> `mount` / `libmount1` / `libsmartcols1` dependencies to the **plain** Debian
> versions, which live **only** on `dhi.io`. So `fuse3` cannot be resolved from
> `deb.debian.org` alone and the install fails with held-broken-packages.
> Disabling AI Governance restores the default behaviour above. To keep it
> enabled, do one of:
>
> 1. **Allow `dhi.io`** in the org/AI-Governance network policy (admin) — then the
>    hook installs `fuse3` as verified above.
> 2. **Use a non-DHI base** (a Debian/Ubuntu workload): its `fuse3` resolves
>    cleanly from `deb.debian.org` / the Ubuntu mirrors with no `dhi.io` pin.
> 3. **Pre-bake `fuse3`** into the workload image so no install hook runs.
>
> (The hook tolerating `apt-get update` errors is still correct — it just can't
> manufacture the `+dhi4` packages the DHI base pins to. Tracked as
> [issue #14](https://github.com/ajeetraina/sbx-kits-box/issues/14).)

## Authentication

Box Mount v0.9.2 authenticates from `~/.box-mount/box-config.json` and accepts
**only** `auth_type` **`oauth`** or **`jwt`**; a bare developer token or
Client-Credentials-Grant (CCG) creds are **not** supported. The credential lives
**on disk in the sandbox** (box-mount signs/refreshes it itself); it can't come
from `sbx secret`, whose proxy only rewrites outbound headers (see the follow-up).

> ⚠️ **Security trade-off: the agent can read the Box credential.** Because
> box-mount authenticates locally, the credential (OAuth refresh token, or the JWT
> private key) sits in the sandbox filesystem, and box-mount runs as the **same
> `agent` user** the agent does; sbx has no in-VM privilege separation. So this
> **departs from sbx's usual guarantee that secrets never enter the sandbox**; that
> guarantee only covers proxy-injected credentials. The Box credential is typically
> broader than the mounted folder (it can call the Box API as that app/user), so
> only put it in sandboxes you trust with it. Keeping it off the sandbox entirely
> requires the `credential@1.oauth` route (see the follow-up), not yet available.

**Verified end-to-end (OAuth):** in the sandbox run `box-mount config` → choose
`1` (oauth) → enter the app's Client ID + Secret → complete the browser sign-in →
paste the `code`. That writes `box-config.json` + `credentials.json` (with a real
refresh token). Then `box-mount mount ~/box 0` mounts the account and **both reads
and writes sync** (writes require `upload.app.box.com` in the allow-list; see
[Network allowlist](#network-allowlist)).

**You don't have to type creds interactively.** `box-mount config` is only a
convenience that writes those two JSON files; stage them yourself instead (via a
read-only workspace mount, an init step, etc.):

- **JWT (fully hands-off):** `box-config.json` =
  `{"auth_type":"jwt","jwt_config_path":"/path/to/box-jwt-config.json"}` plus the
  staged key JSON. No sign-in, no prompt; box-mount mints/refreshes from the key.
- **OAuth (one-time sign-in, then automated):** sign in once, then reuse the
  resulting `credentials.json` (it holds a long-lived `refresh_token`) alongside
  `box-config.json`; box-mount refreshes on its own.

See [`box-mount-context.md`](box-mount-context.md) for the agent-facing usage.

> **Follow-up: keeping the credential off disk.** The above stages the credential
> as a file in the sandbox. `sbx secret` can't do this; it only rewrites outbound
> headers and never places a value on disk, and box-mount does its own OAuth
> refresh / JWT signing, so a proxy-injected header can't satisfy it. The only
> sbx-native, secret-safe route is `credential@1.oauth` (proxy intercepts Box's
> `/oauth2/token`, serves sentinel tokens, refreshes host-side), but Box's
> **confidential-client** refresh (`client_secret` at the token endpoint) means it
> depends on that being supported. Tracked with the sbx team in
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

- **runtime**: the running client's Box egress: `api.box.com`,
  `upload.app.box.com` (**uploads, required for writes**), `upload.box.com`
  (legacy), `dl.boxcloud.com`, `*.boxcloud.com`, `client-log.box.com`,
  `*.services.box.net`, `*.realtime.services.box.net`, `*.boxcdn.net`.
- **install**: apt hosts for the FUSE install hook: `dhi.io`, `deb.debian.org`,
  and the Ubuntu mirrors.

> **Writes need `upload.app.box.com`.** box-mount 0.9.2 uploads there (not
> `upload.box.com`); without it, reads work but every write is 403'd by the
> proxy. Verified end-to-end; see [Authentication](#authentication).

If a request is blocked, find the host with `sbx policy log <sandbox>` and add it
to `box-mount.yaml`. Note: sbx `*` matches a single label, so nested realtime
endpoints need their own `*.realtime.services.box.net` entry.
