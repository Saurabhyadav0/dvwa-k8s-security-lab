# DVWA on Kubernetes (AccuKnox assignment)

This project has two parts.

Part 1: a slide deck about Kubernetes security. See `slides/DECK.md`.

Part 2: a local Kubernetes cluster running DVWA, with 3 attack demos.

## What runs

- A kind cluster named `dvwa-lab`
- Namespace `dvwa`
- Pod `dvwa-db` (MariaDB) with a 1Gi volume
- Pod `dvwa` (DVWA app) on port 30080

## Needs

- Docker running
- kind
- kubectl
- curl

## Run

```bash
cd ~/Desktop/assignment--AccuKnox
./cluster/up.sh
```

Open http://127.0.0.1:30080 and log in with `admin` / `password`.

Set DVWA security to `low`.

## Demo attacks

```bash
./demo/attacks.sh
```

This runs 3 attacks and saves proof in `demo/evidence/`.

1. SQL injection: `1' UNION SELECT user, password FROM users #`
2. Command injection: `127.0.0.1; id; uname -a`
3. Reflected XSS: `<script>alert(document.cookie)</script>`

## Stop

```bash
./cluster/down.sh
```

## Notes

- All commands use the `kind-dvwa-lab` context. They do not touch other clusters.
- Keep this app local only. It is deliberately vulnerable.
