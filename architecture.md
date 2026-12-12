# Architecture

A production-style AWS platform for a three-part app: a single-page **frontend**, a Node.js **backend** API, and a **MongoDB-compatible database** (Amazon DocumentDB). Everything is defined in Terraform and shipped through GitHub Actions. There are two identical-in-shape environments, **dev** and **prod**, in `ap-south-1` (Mumbai).

## At a glance

```mermaid
flowchart LR
    user([User]) -->|HTTP/HTTPS| alb

    subgraph vpc["VPC (per environment)"]
        subgraph public["Public subnets"]
            alb[Application Load Balancer]
            nat[NAT gateway]
        end
        subgraph app["Private app subnets"]
            fe[ECS Fargate: frontend<br/>nginx :8080]
            be[ECS Fargate: backend<br/>Node.js :3000]
        end
        subgraph data["Private data subnets (no internet route)"]
            docdb[(DocumentDB cluster<br/>:27017, TLS)]
        end
    end

    alb -->|"/ (default)"| fe
    alb -->|"/api, /api/*"| be
    be -->|MONGODB_URI| docdb
    fe & be -->|pull images, logs, secrets| nat
    nat --> aws[ECR, CloudWatch,<br/>Secrets Manager]

    sm[Secrets Manager] -.->|MONGODB_URI injected at start| be
    cw[CloudWatch alarms] --> sns[SNS topic] --> email([Email])
    backup[AWS Backup vault] -.->|daily + monthly| docdb
```

| Concern | Service | Module |
|---|---|---|
| Network | VPC, 3 subnet tiers, IGW, NAT, S3 gateway endpoint, flow logs | `terraform/modules/network` |
| Images | ECR, one repo per service, immutable tags, scan on push | `terraform/modules/ecr` |
| Ingress | ALB, path routing, optional HTTPS, access logs to S3 | `terraform/modules/alb` |
| Compute | ECS cluster on Fargate and Fargate Spot | `terraform/modules/ecs-cluster` |
| Services | Task definition, IAM, logs, SG, autoscaling, rollback | `terraform/modules/ecs-service` |
| Database | DocumentDB, KMS, TLS, audit/profiler logs, secret | `terraform/modules/documentdb` |
| Monitoring | CloudWatch alarms, SNS, dashboard | `terraform/modules/monitoring` |
| Backups | AWS Backup vault and plan | `terraform/modules/backup` |
| Wiring | Combines all modules for one environment | `terraform/platform` |
| Environments | dev and prod roots with their own state | `terraform/envs/{dev,prod}` |
| One-time setup | State bucket, GitHub OIDC, CI roles | `terraform/bootstrap` |

## Network layout

Each environment has its own VPC. Subnets are `/24`s carved from the VPC `/16`, one per AZ per tier.

| Tier | dev (`10.10.0.0/16`) | prod (`10.20.0.0/16`) | Route to internet | What lives there |
|---|---|---|---|---|
| Public | `10.10.0-1.0/24` | `10.20.0-2.0/24` | Internet gateway | ALB, NAT gateway(s) |
| App (private) | `10.10.10-11.0/24` | `10.20.10-12.0/24` | NAT gateway | ECS tasks |
| Data (private) | `10.10.20-21.0/24` | `10.20.20-22.0/24` | None | DocumentDB |

- dev uses 2 AZs and **one shared NAT gateway** to keep cost down.
- prod uses 3 AZs and **one NAT gateway per AZ**, so losing an AZ doesn't cut the others off.
- An **S3 gateway endpoint** on the app route tables keeps ECR image-layer downloads off the NAT gateway (free, and cheaper NAT bills).
- **VPC flow logs** record rejected traffic to CloudWatch Logs.

### Security groups

```mermaid
flowchart LR
    internet((0.0.0.0/0)) -->|80, 443| albsg[alb SG]
    albsg -->|8080| fesg[frontend SG]
    albsg -->|3000| besg[backend SG]
    besg --- dbc[db-clients SG]
    dbc -->|27017| dbsg[docdb SG]
```

- Only the ALB is reachable from the internet. Tasks have no public IPs.
- The database accepts connections only from members of the `db-clients` security group, which only the backend service carries. The frontend cannot reach the database.

## Request and data flow

1. A browser requests `https://<alb>/`. The ALB's default rule forwards to the **frontend** target group; nginx serves the built SPA and falls back to `index.html` for client-side routes.
2. The SPA calls the API on the same origin under `/api/...`. The ALB rule for `/api` and `/api/*` forwards to the **backend** target group. No CORS setup is needed.
3. The backend reads `MONGODB_URI` from its environment. ECS injected it at task start from **Secrets Manager** (the execution role may read only that secret and decrypt with only that KMS key).
4. The backend connects to the **DocumentDB cluster endpoint** over TLS, verifying the server with the AWS CA bundle baked into the image at `/etc/ssl/docdb/global-bundle.pem`. Reads may go to replicas (`readPreference=secondaryPreferred`).
5. Container stdout/stderr goes to CloudWatch Logs (`/ecs/<project>-<env>-<service>`).

Health checks: the ALB polls `/` on the frontend and `/api/health` on the backend. `/api/health` should not touch the database, so a database blip doesn't take every task out of the load balancer at once.

## Environments

Both environments call the same `terraform/platform` module, so they can differ only in size, never in shape. Each has its own state file and its own GitHub environment.

| Setting | dev | prod |
|---|---|---|
| AZs | 2 | 3 |
| NAT gateways | 1 shared | 1 per AZ |
| Fargate capacity | Fargate Spot | On-demand Fargate |
| Frontend tasks (CPU/mem, min-max) | 0.25 vCPU / 512 MB, 1-2 | 0.5 vCPU / 1 GB, 2-6 |
| Backend tasks (CPU/mem, min-max) | 0.25 vCPU / 512 MB, 1-2 | 0.5 vCPU / 1 GB, 2-8 |
| DocumentDB | 1 x `db.t4g.medium` | 2 x `db.r6g.large` (writer + replica) |
| DocumentDB PITR retention | 1 day | 14 days |
| AWS Backup daily / monthly | 7 / 30 days | 35 / 365 days |
| Log retention | 14 days | 90 days |
| Deletion protection (ALB, DB) | Off | On |
| ECS Exec into tasks | On | Off |
| Deploys | Automatic on merge | Waits for a reviewer on the `prod` environment |

Sizes live in `terraform/envs/<env>/terraform.tfvars`.

## CI/CD

All AWS access from GitHub uses **OIDC**: no long-lived keys exist anywhere. The bootstrap creates three roles, each trusted only by this repository.

| Role | Trusted for | Can do |
|---|---|---|
| `<project>-github-plan` | Pull requests and `main` | Read-only + state lock file |
| `<project>-github-apply` | Jobs in the `dev`/`prod` GitHub environments | Apply Terraform (admin) |
| `<project>-github-deploy` | Jobs in the `dev`/`prod` GitHub environments | Push to ECR, register task definitions, update ECS services |

```mermaid
flowchart TD
    pr[Pull request] --> ci[CI: fmt, validate, tflint, Trivy IaC,<br/>app lint/test/build, image build + Trivy scan]
    pr -->|terraform/** changed| plan[Terraform plan dev + prod<br/>posted as PR comments]
    merge[Merge to main] -->|terraform/** changed| tfdev[Apply dev] --> gate1{{prod reviewer approves}} --> tfprod[Apply prod]
    merge -->|frontend/, backend/, docker/ changed| build[Build image once<br/>tag = commit SHA<br/>push to dev ECR]
    build --> ddev[Deploy to dev ECS<br/>wait until stable] --> gate2{{prod reviewer approves}}
    gate2 --> promote[Copy the same image<br/>to prod ECR] --> dprod[Deploy to prod ECS<br/>wait until stable]
```

How an app deploy works (`.github/actions/ecs-deploy`):

1. Read the newest task definition revision for the service. It carries Terraform's latest settings (env vars, CPU, memory, secrets).
2. Swap in the new image and register a new revision.
3. Update the service and wait until it is stable. ECS starts new tasks, waits for ALB health checks, then drains old ones (`minimumHealthyPercent=100`, `maximumPercent=200`).
4. If new tasks keep failing, the **deployment circuit breaker** rolls back to the last working revision by itself.

The same image is promoted from dev to prod, so prod runs exactly what was tested in dev.

Terraform and app deploys are separate on purpose: Terraform owns the shape of the task definition, CI owns which image runs. The ECS service ignores `task_definition` changes in Terraform, so an infra apply never rolls back an app release. Terraform-side task changes reach running tasks on the next app deploy (or a manual run of the deploy workflow).

All AWS workflows stay switched off until the repository variable `AWS_ENABLED` is `true`, so the repo is safe to push before any AWS account exists.

## Monitoring and alerting

Every alarm sends to one SNS topic per environment (`<project>-<env>-alerts`), with email subscriptions from `alert_emails`. Alarms also notify when they recover.

| Alarm | Fires when |
|---|---|
| ALB 5xx | The load balancer itself returns more than 10 5xx in 5 minutes (no healthy targets, timeouts) |
| Service 5xx | A service returns more than 10 5xx in 5 minutes |
| Latency p95 | A service's p95 response time is over 1.5 s for 10 minutes |
| Unhealthy targets | Any target fails health checks for 3 minutes |
| ECS CPU / memory | A service averages over 85% for 10 minutes (autoscaling targets are 60% CPU, 75% memory) |
| No running tasks | A service has zero running tasks for 3 minutes |
| DocumentDB CPU | Over 80% for 15 minutes |
| DocumentDB memory | Freeable memory under 256 MB |
| DocumentDB connections | Over 400 (usually a connection leak) |

A CloudWatch dashboard (`<project>-<env>-overview`) shows requests and errors, p95 latency per service, ECS CPU and memory, DocumentDB CPU and connections, and alarm states. Container Insights is on for the cluster. DocumentDB exports audit and slow-query (profiler, over 200 ms) logs to CloudWatch.

## Backups and recovery

- **DocumentDB continuous backups** allow point-in-time restore within the retention window (1 day dev, 14 days prod).
- **AWS Backup** takes daily snapshots (kept 7/35 days) and monthly snapshots (kept 30/365 days) into a KMS-encrypted vault.
- prod has deletion protection on the cluster and takes a final snapshot if it is ever destroyed.
- Restore steps are in [docs/runbook.md](docs/runbook.md).

## Security

- No long-lived AWS keys: GitHub uses OIDC, tasks use IAM roles.
- Least privilege per service: separate execution and task roles; only the backend's execution role can read the database secret.
- Encryption: DocumentDB storage and its secret use a customer-managed KMS key with rotation; the backup vault has its own key; ECR uses KMS; state bucket is encrypted and versioned.
- TLS to the database is enforced by the cluster parameter group.
- ALB drops invalid headers; HTTPS uses the TLS 1.2/1.3 policy and HTTP redirects to HTTPS once a certificate is set.
- Containers run as non-root users. Images are scanned on push (ECR) and in CI (Trivy, fails on fixable critical issues).
- Terraform is scanned with Trivy and tflint in CI.

## Design decisions

- **ECS Fargate over EKS.** Two stateless services don't need a Kubernetes control plane. Fargate removes node patching and is cheaper at this size. The module boundaries (network, ingress, compute, data) would carry over to EKS if the app grew.
- **DocumentDB over self-hosted MongoDB.** Managed backups, replicas, patching and encryption. Watch for MongoDB features DocumentDB doesn't support (for example retryable writes, which is why `retryWrites=false`).
- **One ALB, path-based routing.** Frontend and API share an origin, which avoids CORS and a second load balancer.
- **Build once, promote.** The prod image is a copy of the tested dev image, not a rebuild.
- **Same module for both environments.** Differences are only in tfvars, so dev is a faithful rehearsal for prod.
- **S3-native state locking** (Terraform 1.10+) instead of a DynamoDB lock table.

## Cost drivers

The always-on costs, roughly in order: DocumentDB instances, NAT gateways (hourly plus per-GB), the ALB, and Fargate tasks. dev is sized to keep these low (one NAT, one small DB instance, Spot tasks). To pause dev, scale both services to 0 and stop the DocumentDB cluster; see the runbook.
