## Box Mount: two-way folder sync

The `box-mount` CLI (v0.9.2) is on PATH, with an `agent-mount` alias. It mounts
Box content into a local directory over FUSE and keeps it in two-way sync.

Prerequisites in this sandbox:
 - FUSE 3 (`fusermount3`) installed and `/dev/fuse` present — needed to mount.
 - Box credentials configured in `~/.box-mount/box-config.json` (see below).

Configure auth once (nothing is pre-wired):

    box-mount config        # interactive: choose JWT or OAuth

Or write `~/.box-mount/box-config.json` yourself — JWT (service account):

    {"auth_type": "jwt", "jwt_config_path": "/absolute/path/to/box-jwt-config.json"}

or OAuth (client id/secret; tokens land in ~/.box-mount/credentials.json):

    {"auth_type": "oauth", "client_id": "...", "client_secret": "..."}

Mount a Box folder and keep it in two-way sync:

    # <local-dir>: absolute path to sync into
    # <box-id>:    the folder id (number at the end of the folder URL on box.com; 0 = whole account)
    box-mount mount "/home/agent/workspace/box" "123456789"
    box-mount status        # look for "mountReady": true
    box-mount unmount       # takes no path; waits up to 120s for changes to reach Box

Important:
 - Keep `~/.box-mount/` private (mode 0700); it holds Box API credentials.
 - Avoid atomic-save (temp-file + rename) edits inside the mount; they break Box
   file version history.
