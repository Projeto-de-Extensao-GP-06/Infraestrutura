#!/usr/bin/env bash
set -euo pipefail

# ------------------------------------------------------------------------------
# deploy.sh - Full Automation Script for Simplified SGPJ Infrastructure
#
# This script handles:
#   1. Building Docker images (frontend, backend, agent)
#   2. Pushing images to ECR
#   3. Running Terraform to provision infrastructure
#   4. (Optional) Running Ansible for configuration
#
# Usage:
#   ./deploy.sh                  # Full deployment (build + push + terraform)
#   ./deploy.sh build            # Only build and push images
#   ./deploy.sh terraform        # Only run terraform apply
#   ./deploy.sh destroy          # Destroy infrastructure
#   ./deploy.sh plan             # Run terraform plan
#
# Prerequisites:
#   - AWS credentials configured (AWS_ACCESS_KEY_ID, AWS_SECRET_ACCESS_KEY, AWS_SESSION_TOKEN)
#   - Docker installed and running
#   - Terraform installed
#   - AWS CLI installed
# ------------------------------------------------------------------------------

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

info()    { echo -e "${BLUE}-${NC} $*"; }
success() { echo -e "   ${GREEN}-${NC} $*"; }
warn()    { echo -e "   ${YELLOW}- ${NC} $*"; }
error()   { echo -e "${RED}-${NC} $*"; exit 1; }

# Get script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TERRAFORM_DIR="$SCRIPT_DIR"

# Check arguments
ACTION="${1:-deploy}"

# Default paths - adjust these to your actual project locations
DEFAULT_FRONTEND_PATH="$SCRIPT_DIR/../../Frontend"
DEFAULT_BACKEND_PATH="$SCRIPT_DIR/../../Backend"
DEFAULT_AGENT_PATH="$SCRIPT_DIR/../../Agent-Backend"
PROJECT_NAME="${PROJECT_NAME:-sgpj}"

# Allow override via environment variables
FRONTEND_PATH="${FRONTEND_PATH:-$DEFAULT_FRONTEND_PATH}"
BACKEND_PATH="${BACKEND_PATH:-$DEFAULT_BACKEND_PATH}"
AGENT_PATH="${AGENT_PATH:-$DEFAULT_AGENT_PATH}"

# Check dependencies
check_dependencies() {
  info "Checking dependencies..."

  command -v docker >/dev/null 2>&1 || error "Docker not found. Please install Docker."
  command -v terraform >/dev/null 2>&1 || error "Terraform not found. Please install Terraform."
  command -v aws >/dev/null 2>&1 || error "AWS CLI not found. Please install AWS CLI."

  success "All dependencies found"
}

# Check AWS credentials
check_aws_credentials() {
  info "Checking AWS credentials..."

  if ! aws sts get-caller-identity >/dev/null 2>&1; then
    echo ""
    echo "  AWS credentials not configured or expired."
    echo "  Please set your AWS credentials:"
    echo ""
    echo "    export AWS_ACCESS_KEY_ID=..."
    echo "    export AWS_SECRET_ACCESS_KEY=..."
    echo "    export AWS_SESSION_TOKEN=..."
    echo ""
    error "AWS credentials invalid or expired"
  fi

  ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
  if [[ -n "${AWS_REGION:-}" ]]; then
    REGION="$AWS_REGION"
  else
    REGION="$(aws configure get region 2>/dev/null || echo "us-east-1")"
  fi

  success "AWS credentials valid (Account: $ACCOUNT_ID, Region: $REGION)"
}

# Initialize Terraform
terraform_init() {
  info "Initializing Terraform..."
  cd "$TERRAFORM_DIR"
  terraform init
  success "Terraform initialized"
}

# Build Docker images
build_images() {
  info "Building Docker images..."

  # Build Frontend
  if [[ -d "$FRONTEND_PATH" ]]; then
    info "Building Frontend image..."
    cd "$FRONTEND_PATH"
    if [[ -f "package.json" ]]; then
      npm ci --silent
      npm run build
    fi
    docker build -t sgpj-frontend:latest .
    success "Frontend image built"
  else
    error "Frontend path not found: $FRONTEND_PATH"
  fi

  # Build Backend
  if [[ -d "$BACKEND_PATH" ]]; then
    info "Building Backend image..."
    cd "$BACKEND_PATH"
    if [[ -f "pom.xml" ]]; then
      mvn package -DskipTests --batch-mode -q
    fi
    docker build -t sgpj-backend:latest .
    success "Backend image built"
  else
    error "Backend path not found: $BACKEND_PATH"
  fi

  # Build Agent
  if [[ -d "$AGENT_PATH" ]]; then
    info "Building Agent image..."
    cd "$AGENT_PATH"
    docker build --platform linux/amd64 -t sgpj-agent:latest .
    success "Agent image built"
  else
    error "Agent path not found: $AGENT_PATH"
  fi

  cd "$TERRAFORM_DIR"
}

# Push images to ECR
push_images() {
  info "Pushing images to ECR..."

  ECR_REGISTRY="${ACCOUNT_ID}.dkr.ecr.${REGION}.amazonaws.com"

  # Login to ECR
  info "Logging in to ECR..."
  aws ecr get-login-password --region "$REGION" | \
    docker login --username AWS --password-stdin "$ECR_REGISTRY"
  success "Logged in to ECR"

  # Push Frontend
  if [[ -d "$FRONTEND_PATH" ]]; then
    docker tag sgpj-frontend:latest "${ECR_REGISTRY}/sgpj-frontend:latest"
    docker push "${ECR_REGISTRY}/sgpj-frontend:latest"
    success "Frontend image pushed to ECR"
  fi

  # Push Backend
  if [[ -d "$BACKEND_PATH" ]]; then
    docker tag sgpj-backend:latest "${ECR_REGISTRY}/sgpj-backend:latest"
    docker push "${ECR_REGISTRY}/sgpj-backend:latest"
    success "Backend image pushed to ECR"
  fi

  # Push Agent
  if [[ -d "$AGENT_PATH" ]]; then
    docker tag sgpj-agent:latest "${ECR_REGISTRY}/sgpj-agent:latest"
    docker push "${ECR_REGISTRY}/sgpj-agent:latest"
    success "Agent image pushed to ECR"
  fi
}

# Run Terraform plan
terraform_plan() {
  info "Running Terraform plan..."
  cd "$TERRAFORM_DIR"

  if [[ ! -f "terraform.tfvars" ]]; then
    warn "terraform.tfvars not found. Using example variables."
    warn "Please create terraform.tfvars from terraform.tfvars.example"
  fi

  terraform plan
  success "Terraform plan completed"
}

# Run Terraform apply
terraform_apply() {
  info "Running Terraform apply..."
  cd "$TERRAFORM_DIR"

  if [[ ! -f "terraform.tfvars" ]]; then
    warn "terraform.tfvars not found. Using example variables."
    warn "Please create terraform.tfvars from terraform.tfvars.example"
  fi

  terraform apply
  success "Terraform apply completed"
}

# Refresh app containers on already-running EC2s through Systems Manager.
refresh_services() {
  local component instance_ids command_id instance_id status attempt
  for component in frontend backend; do
    if [[ "$component" == "backend" && -z "$(terraform output -raw app_secrets_arn 2>/dev/null || true)" ]]; then
      warn "Skipping Backend/Agent container refresh: app_secrets_arn is not configured."
      continue
    fi

    instance_ids=$(aws ec2 describe-instances \
      --filters "Name=tag:Name,Values=${PROJECT_NAME}-${component}" "Name=instance-state-name,Values=running" \
      --query 'Reservations[].Instances[].InstanceId' --output text 2>/dev/null || true)
    [[ -z "$instance_ids" || "$instance_ids" == "None" ]] && { warn "No running ${component} instances found; first boot will use the new image."; continue; }

    for instance_id in $instance_ids; do
      if ! command_id=$(aws ssm send-command --instance-ids "$instance_id" \
        --document-name AWS-RunShellScript \
        --parameters "commands=[\"sudo /usr/local/bin/sgpj-deploy-${component}\"]" \
        --query 'Command.CommandId' --output text 2>/dev/null); then
        warn "SSM is not ready on $instance_id; cloud-init will pull the published image on first boot."
        continue
      fi

      status="Pending"
      for attempt in $(seq 1 36); do
        status=$(aws ssm get-command-invocation --command-id "$command_id" --instance-id "$instance_id" \
          --query Status --output text 2>/dev/null || echo "Pending")
        [[ "$status" == "Success" || "$status" == "Failed" || "$status" == "Cancelled" || "$status" == "TimedOut" ]] && break
        sleep 5
      done
      [[ "$status" == "Success" ]] || error "${component} refresh failed on $instance_id (SSM status: $status)"
      success "${component} refreshed on $instance_id"
    done
  done
}

# Run Terraform destroy
terraform_destroy() {
  info "Running Terraform destroy..."
  cd "$TERRAFORM_DIR"

  terraform destroy
  success "Terraform destroy completed"
}

# Main execution
main() {
  check_dependencies
  check_aws_credentials

  echo ""
  echo "----------------------------------------------------------"
  echo "   SGPJ Simplified Infrastructure Deployment"
  echo "----------------------------------------------------------"
  echo "  Action: $ACTION"
  echo "  Region: $REGION"
  echo "  Account: $ACCOUNT_ID"
  echo "----------------------------------------------------------"
  echo ""

  case "$ACTION" in
    build)
      build_images
      push_images
      ;;
    terraform)
      terraform_init
      terraform_apply
      ;;
    plan)
      terraform_init
      terraform_plan
      ;;
    destroy)
      terraform_init
      terraform_destroy
      ;;
    deploy)
      terraform_init
      terraform_apply
      REGION="$(terraform output -raw aws_region)"
      PROJECT_NAME="$(terraform output -raw project_name)"
      build_images
      push_images
      refresh_services
      ;;
    *)
      echo ""
      echo "Usage:"
      echo "  $0 deploy    - Full deployment (build + push + terraform)"
      echo "  $0 build    - Build and push images only"
      echo "  $0 terraform - Run terraform apply only"
      echo "  $0 plan     - Run terraform plan only"
      echo "  $0 destroy  - Destroy infrastructure"
      echo ""
      error "Invalid action: $ACTION"
      ;;
  esac

  echo ""
  echo "----------------------------------------------------------"
  echo "  Deployment completed successfully!"
  echo "----------------------------------------------------------"
  echo ""
}

main "$@"
