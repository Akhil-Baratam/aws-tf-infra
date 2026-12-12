# Runbook

Commands assume `ENV=dev` or `ENV=prod`, `PROJECT=platform`, `AWS_REGION=ap-south-1`, and an AWS profile with access to the account.

```bash
export ENV=dev PROJECT=platform AWS_REGION=ap-south-1
export CLUSTER=$PROJECT-$ENV-cluster
```

## 1. First-time setup

### 1.1 Bootstrap (once per AWS account)

Creates the state bucket, the GitHub OIDC provider and the three CI roles. Uses local state; keep `terraform/bootstrap/terraform.tfstate` somewhere safe (it is git-ignored).

```bash
make bootstrap-plan      # review
make bootstrap-apply
terraform -chdir=terraform/bootstrap output
```

### 1.2 Configure GitHub

Repository **variables** (Settings > Secrets and variables > Actions > Variables):

| Variable | Value |
|---|---|
| `AWS_REGION` | `ap-south-1` |
| `PROJECT` | `platform` (must match tfvars) |
| `TF_STATE_BUCKET` | `state_bucket` output |
| `AWS_PLAN_ROLE_ARN` | `plan_role_arn` output |
| `AWS_APPLY_ROLE_ARN` | `apply_role_arn` output |
| `AWS_DEPLOY_ROLE_ARN` | `deploy_role_arn` output |
| `AWS_ENABLED` | `true` (switches on every AWS workflow) |

**Environments** (Settings > Environments): create `dev` and `prod`. On `prod`, add yourself as a required reviewer and allow only the `main` branch.

Set `alert_emails` in both tfvars files and confirm the subscription email AWS sends.

### 1.3 First apply (per environment)

The ECS services need an image to start, so create the repositories first, push an `initial` image, then apply everything.

```bash
export TF_STATE_BUCKET=<state_bucket output>
make init ENV=$ENV

# 1. ECR only
terraform -chdir=terraform/envs/$ENV apply -target=module.platform.module.ecr

# 2. Push initial images
REGISTRY=$(aws sts get-caller-identity --query Account --output text).dkr.ecr.$AWS_REGION.amazonaws.com
aws ecr get-login-password | docker login --username AWS --password-stdin $REGISTRY
docker buildx build --platform linux/amd64 -f docker/frontend.Dockerfile --build-context platform=docker \
  -t $REGISTRY/$PROJECT-$ENV/frontend:initial --push frontend
docker buildx build --platform linux/amd64 -f docker/backend.Dockerfile \
  -t $REGISTRY/$PROJECT-$ENV/backend:initial --push backend

# 3. Everything else
make plan ENV=$ENV && make apply ENV=$ENV
make output ENV=$ENV     # app_url is the address to open
```

From here, merges to `main` deploy through GitHub Actions.

### 1.4 HTTPS

1. Request an ACM certificate in `ap-south-1` for your domain and validate it with DNS.
2. Set `certificate_arn` in the env's tfvars and apply. Port 80 then redirects to 443.
3. Point your domain at the ALB (`alb_dns_name`, alias record in Route 53 or a CNAME elsewhere).

## 2. Deploying

| What | How |
|---|---|
| App change | Merge to `main`. dev deploys; approve the `prod` environment in the Actions run to promote. |
| Infra change | Open a PR (plans are posted as comments), merge, then approve `prod` in the Terraform apply run. |
| Redeploy without a code change | Actions > Deploy app > Run workflow (pick the service). |
| Infra-only task change (env var, CPU) | Apply Terraform, then run Deploy app for that service so tasks pick it up. |

## 3. Rolling back

The circuit breaker rolls back by itself when new tasks fail to start or fail health checks. To roll back a release that is healthy but wrong:

```bash
# List recent revisions
aws ecs list-task-definitions --family-prefix $PROJECT-$ENV-backend --sort DESC --max-items 5

# Point the service at the previous one
aws ecs update-service --cluster $CLUSTER --service backend \
  --task-definition $PROJECT-$ENV-backend:<revision>
aws ecs wait services-stable --cluster $CLUSTER --services backend
```

Then revert the commit on `main` so the next deploy doesn't bring the bad version back.

For Terraform, revert the commit and let the pipeline apply it.

## 4. Everyday operations

**Logs**

```bash
aws logs tail /ecs/$PROJECT-$ENV-backend --follow
aws logs tail /ecs/$PROJECT-$ENV-backend --since 1h --filter-pattern ERROR
```

**Service state and recent events**

```bash
aws ecs describe-services --cluster $CLUSTER --services frontend backend \
  --query 'services[].{name:serviceName,running:runningCount,desired:desiredCount,events:events[:3].message}'
```

**Shell into a task (dev only, ECS Exec)**

```bash
TASK=$(aws ecs list-tasks --cluster $CLUSTER --service-name backend --query 'taskArns[0]' --output text)
aws ecs execute-command --cluster $CLUSTER --task $TASK --container backend --interactive --command sh
```

**Scale by hand** (autoscaling may move it back within its min/max)

```bash
aws ecs update-service --cluster $CLUSTER --service backend --desired-count 3
```

To change the limits for good, edit `min_count`/`max_count` in tfvars.

**Pause dev to save money**

```bash
aws application-autoscaling register-scalable-target --service-namespace ecs \
  --resource-id service/$CLUSTER/frontend --scalable-dimension ecs:service:DesiredCount --min-capacity 0 --max-capacity 0
aws application-autoscaling register-scalable-target --service-namespace ecs \
  --resource-id service/$CLUSTER/backend --scalable-dimension ecs:service:DesiredCount --min-capacity 0 --max-capacity 0
aws docdb stop-db-cluster --db-cluster-identifier $PROJECT-dev-docdb
```

Resume with `aws docdb start-db-cluster ...` and a Terraform apply (which restores the scaling limits). AWS starts a stopped DocumentDB cluster again on its own after 7 days.

## 5. Alarm responses

| Alarm | First checks |
|---|---|
| `*-no-running-tasks` / `*-unhealthy-targets` | Service events (above). Common causes: image can't be pulled, app crashes on start (check logs), health check path not returning 200, secret unreadable. |
| `*-5xx` | Backend logs for stack traces. `alb-5xx` alone (no target 5xx) means no healthy targets or timeouts. |
| `*-latency-p95` | DocumentDB CPU and profiler log (`/aws/docdb/<cluster>/profiler`) for slow queries; ECS CPU. |
| `*-cpu-high` / `*-memory-high` | Is autoscaling at `max_count`? Raise it or the task size. Memory climbing steadily means a leak. |
| `docdb-cpu-high` | Profiler log for slow queries, missing indexes. |
| `docdb-connections-high` | Backend opening a client per request instead of reusing one. |
| `docdb-freeable-memory-low` | Working set outgrew the instance; move up an instance class. |

## 6. Database

**Get the connection string**

```bash
aws secretsmanager get-secret-value --secret-id $PROJECT-$ENV/docdb/connection \
  --query SecretString --output text | jq -r .MONGODB_URI
```

The cluster is only reachable from inside the VPC (the backend's security group). Connect through ECS Exec into a backend task (dev).

**Point-in-time restore**

Restores always create a new cluster; nothing is overwritten.

```bash
aws docdb restore-db-cluster-to-point-in-time \
  --source-db-cluster-identifier $PROJECT-$ENV-docdb \
  --db-cluster-identifier $PROJECT-$ENV-docdb-restore \
  --restore-to-time 2026-01-01T10:00:00Z \
  --db-subnet-group-name $PROJECT-$ENV-docdb \
  --vpc-security-group-ids <docdb SG id>
aws docdb create-db-instance --db-instance-identifier $PROJECT-$ENV-docdb-restore-1 \
  --db-cluster-identifier $PROJECT-$ENV-docdb-restore --db-instance-class db.t4g.medium --engine docdb
```

Check the data, then either copy what you need back, or switch the app over by editing `host` and `MONGODB_URI` in the secret and running Deploy app for the backend. Bring the restored cluster under Terraform (or delete it) afterwards.

**Restore from AWS Backup**: AWS Backup console > Backup vaults > `<project>-<env>-vault` > pick a recovery point > Restore.

**Rotate the master password**

```bash
terraform -chdir=terraform/envs/$ENV apply -replace=module.platform.module.documentdb.random_password.master
```

Then run Deploy app for the backend so new tasks read the new secret.

## 7. Tearing down

dev can be destroyed outright:

```bash
terraform -chdir=terraform/envs/dev destroy
```

prod has deletion protection on the ALB and DocumentDB. Set it off deliberately (in code, reviewed) before a destroy; a final DocumentDB snapshot is kept.
