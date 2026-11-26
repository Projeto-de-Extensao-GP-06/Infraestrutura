# ------------------------------------------------------------------------------
# Storage - EFS and S3 (S3 disabled for AWS Academy)
# ------------------------------------------------------------------------------

# EFS File System - Commented out as not needed per diagram
# resource "aws_efs_file_system" "shared" {
#   creation_token = "${var.project_name}-efs"
#   encrypted      = true
#
#   tags = {
#     Name = "${var.project_name}-efs"
#   }
# }
#
# # Security Group for EFS
# resource "aws_security_group" "efs" {
#   name_prefix = "${var.project_name}-efs-"
#   vpc_id      = aws_vpc.main.id
#
#   ingress {
#     from_port   = 2049
#     to_port     = 2049
#     protocol    = "tcp"
#     cidr_blocks = [var.vpc_cidr]
#   }
#
#   egress {
#     from_port   = 0
#     to_port     = 0
#     protocol    = "-1"
#     cidr_blocks = ["0.0.0.0/0"]
#   }
#
#   tags = {
#     Name = "${var.project_name}-efs-sg"
#   }
# }
#
# # EFS Mount Target for Private Subnets
# resource "aws_efs_mount_target" "private" {
#   count           = length(aws_subnet.private)
#   file_system_id  = aws_efs_file_system.shared.id
#   subnet_id       = aws_subnet.private[count.index].id
#   security_groups = [aws_security_group.efs.id]
# }

# ------------------------------------------------------------------------------
# S3 Buckets for Data Lake
# ------------------------------------------------------------------------------
# NOTE: S3 buckets are disabled for AWS Academy due to service control policy
# restrictions on object lock configuration. Uncomment if deploying to a
# regular AWS account with full permissions.
# ------------------------------------------------------------------------------

# S3 Bucket for Bronze Layer (Raw Data)
# resource "aws_s3_bucket" "bronze" {
#   bucket = "${var.project_name}-bronze-${random_pet.bronze.id}"
#
#   tags = {
#     Name  = "${var.project_name}-bronze"
#     Layer = "bronze"
#   }
# }
#
# resource "random_pet" "bronze" {
#   length = 4
# }
#
# resource "aws_s3_bucket_versioning" "bronze" {
#   bucket = aws_s3_bucket.bronze.id
#   versioning_configuration {
#     status = "Enabled"
#   }
# }
#
# # S3 Bucket for Silver Layer (Processed Data)
# resource "aws_s3_bucket" "silver" {
#   bucket = "${var.project_name}-silver-${random_pet.silver.id}"
#
#   tags = {
#     Name  = "${var.project_name}-silver"
#     Layer = "silver"
#   }
# }
#
# resource "random_pet" "silver" {
#   length = 4
# }
#
# resource "aws_s3_bucket_versioning" "silver" {
#   bucket = aws_s3_bucket.silver.id
#   versioning_configuration {
#     status = "Enabled"
#   }
# }
#
# # S3 Bucket for Gold Layer (Curated Data)
# resource "aws_s3_bucket" "gold" {
#   bucket = "${var.project_name}-gold-${random_pet.gold.id}"
#
#   tags = {
#     Name  = "${var.project_name}-gold"
#     Layer = "gold"
#   }
# }
#
# resource "random_pet" "gold" {
#   length = 4
# }
#
# resource "aws_s3_bucket_versioning" "gold" {
#   bucket = aws_s3_bucket.gold.id
#   versioning_configuration {
#     status = "Enabled"
#   }
# }
#
# # S3 Bucket for Logs
# resource "aws_s3_bucket" "logs" {
#   bucket = "${var.project_name}-logs-${random_pet.logs.id}"
#
#   tags = {
#     Name = "${var.project_name}-logs"
#   }
# }
#
# resource "random_pet" "logs" {
#   length = 4
# }
#
# resource "aws_s3_bucket_versioning" "logs" {
#   bucket = aws_s3_bucket.logs.id
#   versioning_configuration {
#     status = "Enabled"
#   }
# }
