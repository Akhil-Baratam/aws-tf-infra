# Common tasks. Terraform targets need AWS credentials and TF_STATE_BUCKET.
#   make plan ENV=dev
#   make up            (local stack with docker compose)

ENV ?= dev
TF_DIR := terraform/envs/$(ENV)

.PHONY: help fmt fmt-check validate lint init plan apply output up down logs bootstrap-plan bootstrap-apply

help: ## List targets
	@grep -E '^[a-zA-Z_-]+:.*?## ' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  %-16s %s\n", $$1, $$2}'

fmt: ## Format all Terraform
	terraform fmt -recursive terraform

fmt-check: ## Fail if Terraform is not formatted
	terraform fmt -check -recursive terraform

validate: ## Validate every root module without a backend
	@for d in terraform/envs/dev terraform/envs/prod terraform/bootstrap; do \
		echo "== $$d"; terraform -chdir=$$d init -backend=false -input=false >/dev/null && terraform -chdir=$$d validate || exit 1; \
	done

lint: ## Run tflint
	cd terraform && tflint --init --config $(CURDIR)/.tflint.hcl && tflint --recursive --config $(CURDIR)/.tflint.hcl

init: ## terraform init for ENV
	@test -n "$(TF_STATE_BUCKET)" || (echo "Set TF_STATE_BUCKET (see terraform/bootstrap outputs)"; exit 1)
	terraform -chdir=$(TF_DIR) init -backend-config="bucket=$(TF_STATE_BUCKET)"

plan: init ## terraform plan for ENV
	terraform -chdir=$(TF_DIR) plan -out=tfplan

apply: ## Apply the saved plan for ENV
	terraform -chdir=$(TF_DIR) apply tfplan

output: ## Show outputs for ENV
	terraform -chdir=$(TF_DIR) output

bootstrap-plan: ## Plan the one-time bootstrap (local state)
	terraform -chdir=terraform/bootstrap init && terraform -chdir=terraform/bootstrap plan -out=tfplan

bootstrap-apply: ## Apply the bootstrap plan
	terraform -chdir=terraform/bootstrap apply tfplan

up: ## Run the app locally (frontend, backend, MongoDB, local ALB on :8080)
	docker compose up --build

down: ## Stop the local stack
	docker compose down

logs: ## Follow local logs
	docker compose logs -f
