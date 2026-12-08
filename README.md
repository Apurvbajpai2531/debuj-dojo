# Debug Dojo

[![ci](https://github.com/Apurvbajpai2531/debuj-dojo/actions/workflows/ci.yml/badge.svg)](https://github.com/Apurvbajpai2531/debuj-dojo/actions/workflows/ci.yml)

A gamified DevOps and DevSecOps debugging dojo. Fix broken Linux, SSH, Docker, secrets, firewall and CI setups in a **simulated** Linux terminal. Nothing real is executed, so it is safe and light. It has XP, belts, streaks, a CTF, team rooms, a completion certificate, and an AI Sensei with a Debug Agent that you can watch think.

The repo also ships the whole delivery platform around the app: Docker, Kubernetes, Terraform, Ansible, GitOps with ArgoCD, and observability with Prometheus, Grafana, OpenTelemetry and Jaeger.

![Debug Dojo](screenshot/debug.png)

## Features

- **Simulated shell** with over 100 commands: `ls cd cat chmod chown grep find sed awk sort uniq ps kill ufw ss ssh tar base64`, plus simulators for `docker`, `hadolint`, `trivy` and `npm audit`, and scripts like `./audit.sh`.
- **13 challenges in 5 sections**: Permissions, Hardening, Secrets, Incident response and DevSecOps (Dockerfile, Trivy, dependencies, IAM, SQL injection, open ports).
- **XP, belts, streaks and badges.** XP is computed on the server from solved challenges and hints used, never trusted from the client.
- **CTF mode**: 6 flags hidden in simulated Linux boxes. Flags are checked on the server and points count once.
- **Accounts, leaderboard and team rooms** with join codes.
- **Completion certificate** with a public verify page, so anyone can check a certificate id.
- **Learn and Commands pages**: short lessons and a command reference.
- **Mobile terminal keys** (Tab, arrows, Ctrl+C and symbols) on small screens.

### AI features (Groq)

| Feature | What it does |
|---|---|
| Ask Sensei | One hint for the current challenge. It is told never to give the exact fix |
| Sensei chat | Short guided conversation with your last commands as context |
| Explain | Explains an error message in a few sentences |
| Dojo Tutor | Multi-turn help for a lesson |
| Coach | Reads your progress and suggests what to learn next |
| AI challenge lab | Generates a broken setup from a topic, **verifies the solution in a sandbox**, and asks the model to repair it (up to 3 attempts) |
| Debug Agent | Think, run a command in its own sandbox, read the result, repeat. You watch every step. Agent runs give no XP |

The AI runs server-side through the Groq API, so the key never reaches the browser. Without a key, built-in hints, the built-in manual and demo agent playbooks are used, so nothing is empty.

## Quick start

### Docker
```bash
cp .env.example .env      # optional: add GROQ_API_KEY for the AI features
docker compose up --build
```
Open http://localhost:3000 (the host port is set in `docker-compose.yml`). Health check: `/health`.

### Without Docker
```bash
cd backend
npm ci
npm start
```

### Configuration
| Variable | Default | Purpose |
|---|---|---|
| `PORT` | `3000` | HTTP port |
| `DATA_FILE` | `backend/data/db.json` | Where users, sessions, rooms and certificates are stored |
| `GROQ_API_KEY` | none | Turns on the AI features |
| `GROQ_MODEL` | `openai/gpt-oss-20b` | Model name. `openai/gpt-oss-120b` is slower but more reliable for the agent |
| `GROQ_BASE_URL` | `https://api.groq.com/openai/v1` | Any OpenAI-compatible endpoint |

### Tests and lint
```bash
cd backend
npm test
npm run lint
```

## Architecture

```mermaid
flowchart LR
  B["Browser<br/>single-file UI + simulated shell"] -->|"/api/*"| S["Express API"]
  S --> D[("data/db.json")]
  S -->|"GROQ_API_KEY set"| G["Groq LLM API"]
  S -.->|"fallback"| L["Built-in hints and demo agent"]
```

- `backend/public/index.html`: frontend (vanilla JS, no build step) with the shell simulator, lessons, challenges, CTF and agent view.
- `backend/server.js`: API for auth, progress, leaderboard, rooms, certificates, CTF and the AI endpoints. The browser executes agent commands in its own sandbox. The server only chooses the next step.
- Full endpoint list: [docs/API.md](docs/API.md) and [docs/openapi.yaml](docs/openapi.yaml).

### Platform

```mermaid
flowchart LR
  Dev[Developer] -->|push| GH[GitHub]
  GH --> CI["GitHub Actions<br/>lint, test, gitleaks, CodeQL, Trivy"]
  GH -->|"watches k8s/"| ARGO[ArgoCD]
  ARGO --> K8S["Kubernetes (kind)"]
  TF[Terraform] --> K8S
  ANS[Ansible] --> K8S
  K8S --> APP[Debug Dojo]
  APP -->|"OTLP traces and metrics"| OTEL[OTel Collector]
  OTEL --> JAEGER[Jaeger]
  OTEL --> PROM[Prometheus]
  K8S -->|"cluster metrics"| PROM
  PROM --> GRAF[Grafana]
  JAEGER --> GRAF
```

## Repository layout

```
.
├── backend/            Express API, frontend (public/), tests
├── k8s/                Kubernetes manifests (kustomize)
├── terraform/          Same deployment as code (Kubernetes provider)
├── ansible/            Playbooks that build the whole platform
├── observability/      Prometheus, Grafana, OTel, Jaeger, ArgoCD config
├── docs/               API docs, OpenAPI spec and Postman collection
├── screenshot/         Images used in this README
├── Dockerfile
└── docker-compose.yml
```

## Run on Kubernetes (kind)

```bash
kind create cluster --name dojo
docker build -t apurv25/debug-dojo:latest .
kind load docker-image apurv25/debug-dojo:latest --name dojo
kubectl apply -k k8s
```
Create the secret by hand so the key never enters Git. Run the `read` line on its own, paste the key, then run the rest:
```bash
read -rsp "Groq key: " K; echo
```
```bash
kubectl -n dojo create secret generic debug-dojo-secret --from-literal=GROQ_API_KEY="$K"
unset K
kubectl -n dojo port-forward svc/debug-dojo 3000:80
```
Notes:
- The app keeps its data in one JSON file on a volume (`DATA_FILE=/app/data/db.json`), so it must run as **one replica**.
- On local kind, the hostPath folder is owned by root. If login returns 500, run `docker exec dojo-control-plane chmod -R 777 /mnt/data/debug-dojo` (local only, never on a real server).

## Terraform

Creates the same app in the namespace `dojo-tf` using the Kubernetes provider.
```bash
cd terraform
read -rsp "Groq key: " TF_VAR_groq_api_key; echo; export TF_VAR_groq_api_key
terraform init
terraform plan
terraform apply
kubectl -n dojo-tf port-forward svc/debug-dojo 3001:80
```
`terraform.tfstate` contains the key in plain text and is git-ignored. Use an encrypted remote backend for real work.

## Ansible

Builds the platform end to end: prerequisites, the kind cluster, the app, observability and ArgoCD.
```bash
cd ansible
ansible-galaxy collection install -r requirements.yml
read -rsp "Groq key: " GROQ_API_KEY; echo; export GROQ_API_KEY
ansible-playbook site.yml
```
Useful variants:
```bash
ansible-playbook site.yml --tags app             # only the app
ansible-playbook site.yml --tags observability   # only metrics and tracing
ansible-playbook site.yml --tags verify          # only the health check
ansible-playbook teardown.yml                    # delete the cluster
```
`sudo` is needed only by the `prereqs` role, and only when a tool or Python library is missing.

## Observability and GitOps

```bash
cd observability
./install.sh metrics    # Prometheus, Alertmanager, Grafana, alerts and a Debug Dojo dashboard
./install.sh tracing    # OpenTelemetry Collector and Jaeger
./install.sh argocd     # ArgoCD
./install.sh app        # instrument the app with OpenTelemetry
./install.sh ports      # print the port-forward commands
```

| Tool | Purpose | Local URL |
|---|---|---|
| Grafana | Dashboards for CPU, memory, restarts, pods and HTTP calls | http://localhost:3300 (`admin` / `admin`, local only) |
| Prometheus | Metrics and alert rules (pod not ready, restarts, memory over 85%, deployment unavailable) | http://localhost:9090 |
| Jaeger | Traces, including the outgoing call to the Groq API | http://localhost:16686 |
| ArgoCD | Syncs `k8s/` from Git to the cluster | https://localhost:8080 (`admin`) |

The app is instrumented with OpenTelemetry auto-instrumentation (`observability/app/Dockerfile.otel`), with no code changes. ArgoCD watches the `k8s/` folder through `observability/argocd/application.yaml`, and sync is manual by default. Change the default Grafana and ArgoCD passwords before using any of this outside a laptop.

### Screenshots

**ArgoCD** keeps the cluster in sync with Git.

![ArgoCD](screenshot/argocd.png)

**Grafana** dashboard for the app and the cluster.

![Grafana](screenshot/grafana.png)

**Jaeger** traces from OpenTelemetry.

![Jaeger](screenshot/jaegar.png)

## API and testing

Every endpoint is documented in [docs/API.md](docs/API.md), with an OpenAPI 3 spec in [docs/openapi.yaml](docs/openapi.yaml) and a ready-made Postman collection with tests in `docs/postman/`. Import the collection and the environment, log in once, and run the whole collection.

![Postman](screenshot/postman.png)

From the command line, with Newman:
```bash
npx newman run docs/postman/debug-dojo.postman_collection.json \
  -e docs/postman/debug-dojo.postman_environment.json --delay-request 500
```

## DevSecOps

| Stage | Tool |
|---|---|
| Lint and tests | ESLint, `node --test` |
| Dependency scan | `npm audit`, Dependabot |
| Secret scan | gitleaks in CI, GitHub push protection |
| SAST | CodeQL |
| Image scan | Trivy (fails on fixable HIGH and CRITICAL findings) |
| Runtime hardening | non-root user, read-only filesystem, `cap_drop: ALL`, `no-new-privileges`, Helmet CSP |
| App security | scrypt password hashing, HttpOnly session cookies, constant-time comparisons, rate limiting, input validation, server-side XP and flag checks |
| Secrets handling | never committed: git-ignored files and Kubernetes secrets created by hand |

Pipeline: `.github/workflows/ci.yml` runs lint, tests, scans, the image build, a `/health` smoke test, and pushes the image to GHCR on `main`. Report vulnerabilities as described in [SECURITY.md](SECURITY.md).

## Known limits

- The JSON file store suits a small deployment. Swap it for SQLite or Postgres to scale, and only then run more than one replica.
- CTF boxes live in the page, so a determined player can read the flags from the page source. Move the boxes to the server for a real competition.
- AI quality depends on the model. Small models sometimes return a malformed agent step, and the server recovers what it can. Use `openai/gpt-oss-120b` for better results.
- There is no email verification or password reset yet.