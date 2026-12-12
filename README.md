# aws-tf-infra

A production-style AWS platform for a full-stack app (frontend, Node.js backend, MongoDB-compatible database), built with Terraform and shipped through GitHub Actions.

- **Infrastructure:** VPC across 2-3 AZs, ECS Fargate behind an Application Load Balancer, ECR, Amazon DocumentDB, Secrets Manager, KMS, CloudWatch alarms and dashboard, AWS Backup.
- **Environments:** dev and prod from one shared Terraform module, each with its own state.
- **Delivery:** CI on every PR (Terraform checks, security scans, app tests, image scans), Terraform plans posted on PRs, automatic deploys to dev, approval-gated promotion to prod, automatic rollback on failed deploys.
- **No long-lived AWS keys:** GitHub Actions authenticates with OIDC.

See [architecture.md](architecture.md) for the design and diagrams, and [docs/runbook.md](docs/runbook.md) for setup and operations.

```mermaid
flowchart LR
    user([User]) --> alb[ALB]
    alb -->|/| fe[Frontend<br/>ECS Fargate]
    alb -->|/api/*| be[Backend<br/>ECS Fargate]
    be --> db[(DocumentDB)]
```

## Repository layout

```
.
├── frontend/                  # the SPA (you add it)
├── backend/                   # the Node.js API (you add it)
├── docker/                    # default Dockerfiles, nginx config, local ALB config
├── docker-compose.yml         # local stack: frontend, backend, MongoDB, nginx "ALB"
├── terraform/
│   ├── bootstrap/             # one-time: state bucket, GitHub OIDC, CI roles
│   ├── modules/               # network, ecr, alb, ecs-cluster, ecs-service, documentdb, monitoring, backup
│   ├── platform/              # wires the modules into one environment
│   └── envs/{dev,prod}/       # environment roots: backend config + tfvars
├── .github/
│   ├── workflows/             # ci, terraform-plan, terraform-apply, deploy
│   └── actions/ecs-deploy/    # register task definition + roll the service
├── scripts/                   # helper scripts used by CI
├── docs/runbook.md
├── architecture.md
└── CLAUDE.md
```

## The app contract

The platform expects the app folders to follow a small contract (details in each folder's README):

| | frontend/ | backend/ |
|---|---|---|
| Build | `npm run build` to `dist/` or `build/` | `npm start` (optional `npm run build`) |
| Port | served by nginx on 8080 | `process.env.PORT` (3000) |
| Routes | everything except `/api` | everything under `/api` |
| Health check | `/` | `GET /api/health` returns 200 |
| Config | API base URL `/api` at build time | `MONGODB_URI` from Secrets Manager |

Each folder can ship its own `Dockerfile`; CI uses it instead of the default in `docker/`.

## Quick start

**Locally** (needs Docker):

```bash
make up          # http://localhost:8080
```

**On AWS** (needs an AWS account, Terraform 1.10+, AWS CLI): follow [docs/runbook.md](docs/runbook.md#1-first-time-setup). In short: apply `terraform/bootstrap`, set the GitHub variables it prints, create the `dev` and `prod` GitHub environments, then do the first apply per environment.

Until the repository variable `AWS_ENABLED` is `true`, only the AWS-free CI checks run.

## Common commands

```bash
make help
make fmt validate lint
make plan ENV=dev       # needs TF_STATE_BUCKET
make apply ENV=dev
```
