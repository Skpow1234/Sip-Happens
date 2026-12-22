# Local development

Podman-only workflow: install **Podman**. Scripts call `podman compose`. On Windows, do not use `podman-compose` for builds — it treats `C:\` contexts as git URLs and misses the Containerfile.

Base images are pinned by digest; CVE notes: [image-security](ops/image-security.md).

Windows: start the VM with `podman machine start`. Cap WSL RAM/CPU with [`infra/podman/wslconfig.example`](../infra/podman/wslconfig.example) (`podman machine set` cannot change CPU/memory on WSL). Quit Docker Desktop so only one container VM is resident.

## Optional: local Go / IDE

`go.mod` requires **Go 1.27+** (`toolchain go1.27.5`). If the shell or editor still uses an older Go you will see `packages.Load` / `GOTOOLCHAIN=local` errors.

- **Cursor / VS Code:** set `GOTOOLCHAIN=auto` for gopls:

```json
{
  "go.toolsEnvVars": { "GOTOOLCHAIN": "auto" },
  "gopls": { "build.env": { "GOTOOLCHAIN": "auto" } }
}
```

- **Terminal:** `export GOTOOLCHAIN=auto` before `go test` / `go build`, or install Go 1.27+ system-wide.

Image builds already set `GOTOOLCHAIN=auto`.

## One-command bring-up

```bash
bash scripts/dev-up.sh
```

Uses `infra/compose.yaml` + `infra/compose.dev.yaml` (publishes Postgres, Redis, NATS, MinIO, API, Caddy HTTPS on 8443, and SSH ports). Staging: [compose-environments](ops/compose-environments.md) and `./scripts/stack-up.sh staging`.

## Manual steps (same stack)

```bash
podman compose -f infra/compose.yaml -f infra/compose.dev.yaml build
podman compose -f infra/compose.yaml -f infra/compose.dev.yaml up -d postgres
podman compose -f infra/compose.yaml -f infra/compose.dev.yaml run --rm core-migrate up
podman compose -f infra/compose.yaml -f infra/compose.dev.yaml up -d core-api
```

### Stripe webhooks (signed, local)

`STRIPE_MOCK=1` (Compose default when no secret key) skips real Checkout. For end-to-end `POST /webhooks/stripe`, see [stripe-webhook-local](runbooks/stripe-webhook-local.md).

```bash
podman compose -f infra/compose.yaml -f infra/compose.dev.yaml --profile stripe run --rm stripe-cli \
  listen --forward-to http://core-api:8080/webhooks/stripe
```

Set `STRIPE_WEBHOOK_SECRET` from the CLI output, then recreate `core-api`.

### Background jobs

| Job | Command |
|-----|---------|
| Stripe reconcile (once) | `podman compose -f infra/compose.yaml -f infra/compose.dev.yaml --profile tools run --rm -e JOB_RUN_ONCE=true core-jobs stripe-reconcile` |
| Stripe reconcile (loop) | `podman compose -f infra/compose.yaml -f infra/compose.dev.yaml up -d stripe-reconcile` |
| Order reaper | `podman compose -f infra/compose.yaml -f infra/compose.dev.yaml up -d order-reaper` |
| Outbox dispatch | `podman compose -f infra/compose.yaml -f infra/compose.dev.yaml up -d outbox-dispatch` |
| Inventory reconcile | `podman compose -f infra/compose.yaml -f infra/compose.dev.yaml --profile tools run --rm -e JOB_RUN_ONCE=true core-jobs inventory-reconcile` |
| Fulfillment runner | `podman compose -f infra/compose.yaml -f infra/compose.dev.yaml up -d fulfillment-runner` |
| Outbox DLQ replay | `podman compose -f infra/compose.yaml -f infra/compose.dev.yaml --profile tools run --rm core-jobs outbox-replay` |

`OUTBOX_PUBLISHER=nats` (Compose default) or `log` for structured log-only publish. NATS consumers: [nats-consumer-playbook](ops/nats-consumer-playbook.md).

Inventory reconcile knobs: `JOB_INTERVAL_SECONDS`, `JOB_BATCH_LIMIT`, `JOB_RUN_ONCE`, `INV_RECONCILE_FIX`, `INV_EXPIRE_GRACE_SECONDS`.

### Smoke

```bash
curl -fsS http://localhost:8080/healthz
# {"ok":true}
```

## SSH TUI (demo)

`dev-up` starts `ssh-gateway` and seeds a demo customer linked to the dev SSH key. **Public-key only** — no password.

```bash
ssh -F infra/demo/ssh_config sip-happens
```

Demo keypair + host key are tracked under `infra/demo/` (empty passphrase, local-only). Fixed host key avoids `REMOTE HOST IDENTIFICATION HAS CHANGED` on recreate. See [`infra/demo/README.md`](../infra/demo/README.md).

Dev HMAC is pre-wired: `CORE_API_HMAC_KEY_ID=dev`, `CORE_API_HMAC_KEYS=dev:dev-hmac-secret`.

TUI details: [tui.md](tui.md).

## Stop / clean

```bash
bash scripts/dev-down.sh    # keep volumes
bash scripts/dev-reset.sh   # wipe volumes / local DB data
```
