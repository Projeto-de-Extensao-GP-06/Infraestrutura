# SGPJ Simplified Infrastructure

This directory contains a simplified Terraform configuration for deploying the SGPJ application infrastructure to AWS.

## Architecture Overview

The infrastructure includes:

- **VPC**: Custom VPC with public and private subnets across 2 availability zones
- **Load Balancer**: Application Load Balancer for frontend instances
- **Compute**:
  - 2 Frontend EC2 instances (public subnets)
  - 2 Backend EC2 instances (private subnets)
  - 1 Database EC2 instance (private subnet with MySQL in Docker)
  - Optional: Observability EC2 instance (Grafana, Prometheus, Loki)
- **Storage**:
  - EFS for shared storage
  - S3 buckets for data lake (Bronze, Silver, Gold layers)
  - S3 bucket for logs
- **Container Registry**: ECR repositories for frontend, backend, and agent images
- **Networking**: NAT Gateway, Internet Gateway, Security Groups

## Prerequisites

- AWS account with appropriate permissions
- AWS CLI installed and configured with credentials
- Terraform installed (>= 1.0)
- Docker installed and running
- AWS Key Pair created in your account (for SSH access)

## Quick Start

### 1. Configure Variables

Copy the example variables file and update it with your values:

```bash
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` and set at minimum:
- `key_name`: Your AWS Key Pair name
- `db_password`: Secure password for the database

### 2. Set AWS Credentials

Set your AWS credentials in the terminal:

```bash
export AWS_ACCESS_KEY_ID=your_access_key
export AWS_SECRET_ACCESS_KEY=your_secret_key
export AWS_SESSION_TOKEN=your_session_token  # If using temporary credentials
```

### 3. Run Deployment

The `deploy.sh` script automates the entire deployment process:

```bash
# Full deployment (build images + push to ECR + run Terraform)
./deploy.sh deploy

# Or step by step:
./deploy.sh build        # Build and push Docker images
./deploy.sh terraform    # Run Terraform apply
```

### 4. Access Your Application

After deployment, the Application Load Balancer DNS name will be displayed in the Terraform outputs. You can access your application at:

```
http://<alb-dns-name>
```

## Script Options

The `deploy.sh` script supports multiple actions:

```bash
./deploy.sh deploy     # Full deployment (default)
./deploy.sh build      # Build and push images only
./deploy.sh terraform  # Run terraform apply only
./deploy.sh plan       # Run terraform plan only
./deploy.sh destroy    # Destroy all infrastructure
```

## Project Paths

The script assumes the following project paths (adjust in script or via environment variables):

- Frontend: `../../../Frontend`
- Backend: `../../../Backend`
- Agent: `../../../Agent-Backend`

You can override these by setting environment variables:

```bash
export FRONTEND_PATH=/path/to/frontend
export BACKEND_PATH=/path/to/backend
export AGENT_PATH=/path/to/agent
./deploy.sh deploy
```

## Terraform Commands

You can also use Terraform directly:

```bash
# Initialize Terraform
terraform init

# Plan changes
terraform plan

# Apply changes
terraform apply

# Destroy infrastructure
terraform destroy
```

## Infrastructure Diagram

See the diagram in this folder for a visual representation of the architecture.

## Cost Considerations

This infrastructure includes:
- EC2 instances (t3.small/t3.medium)
- NAT Gateway (hourly charge + data transfer)
- EFS (storage + throughput)
- S3 buckets (storage + requests)
- Application Load Balancer (hourly + LCU hours)

Estimated monthly cost: ~$50-100 USD (depending on usage)

## Security

- Database and backend instances are in private subnets
- Security groups restrict access to necessary ports only
- EFS is encrypted
- ECR repositories have image scanning enabled

## Troubleshooting

### AWS Credentials Issues

If you get credential errors, ensure your AWS credentials are set correctly:

```bash
aws sts get-caller-identity
```

### Docker Build Issues

If Docker builds fail, ensure Docker is running and you have sufficient disk space.

### Terraform State Issues

If Terraform state gets corrupted, you can reset it:

```bash
terraform init -reconfigure
```

## Cleanup

To destroy all infrastructure and clean up resources:

```bash
./deploy.sh destroy
```

**Note**: ECR repositories are protected from accidental deletion. If you need to delete them, you must do so manually from the AWS Console or use `terraform destroy -target` with the specific resources.
