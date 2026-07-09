# Copyright 2024-2025 Gilbert Martin / IRIS Security, Inc.
# All Rights Reserved.

# IRIS Database Module — SQLite for demo, RDS for small+, Aurora for enterprise

resource "aws_db_subnet_group" "iris" {
  count = local.size_db_engine != "sqlite" ? 1 : 0

  name       = "iris-db-${var.environment}"
  subnet_ids = var.subnet_ids

  tags = merge(var.tags, { Name = "iris-db-${var.environment}" })
}

# RDS instance (small, medium, large)
resource "aws_db_instance" "iris" {
  count = local.size_db_engine == "postgres" ? 1 : 0

  identifier     = "iris-${var.organization_name}-${var.environment}"
  engine         = "postgres"
  engine_version = "15.4"

  instance_class    = local.size_db_instance_class
  allocated_storage = local.size_db_storage_gb
  storage_type      = "gp3"
  storage_encrypted = true
  multi_az          = local.size_db_multi_az
  publicly_accessible = false

  db_name  = "iris_${replace(var.organization_name, "-", "_")}"
  username = "iris_admin"
  password = var.db_password

  backup_retention_period = local.size_backup_retention_days
  deletion_protection     = var.environment == "production"

  vpc_security_group_ids = [aws_security_group.iris_db[0].id]
  db_subnet_group_name   = aws_db_subnet_group.iris[0].name

  tags = var.tags

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [password]
  }
}

# Aurora Serverless v2 (enterprise only)
resource "aws_rds_cluster" "iris_aurora" {
  count = local.size_db_engine == "aurora" ? 1 : 0

  cluster_identifier = "iris-${var.organization_name}-${var.environment}"
  engine             = "aurora-postgresql"
  engine_version     = "15.4"

  serverlessv2_scaling_configuration {
    min_capacity = 0.5
    max_capacity = 128
  }

  database_name   = "iris"
  master_username = "iris_admin"
  master_password = var.db_password

  backup_retention_period = local.size_backup_retention_days
  deletion_protection     = true
  storage_encrypted       = true

  vpc_security_group_ids = [aws_security_group.iris_db[0].id]
  db_subnet_group_name   = aws_db_subnet_group.iris[0].name

  tags = var.tags
}

resource "aws_rds_cluster_instance" "iris_aurora" {
  count = local.size_db_engine == "aurora" ? 1 : 0

  identifier         = "iris-${var.organization_name}-${var.environment}-1"
  cluster_identifier = aws_rds_cluster.iris_aurora[0].id
  instance_class     = "db.serverless"
  engine             = aws_rds_cluster.iris_aurora[0].engine
  engine_version     = aws_rds_cluster.iris_aurora[0].engine_version

  tags = var.tags
}

# Security group — no public access, API service only
resource "aws_security_group" "iris_db" {
  count  = local.size_db_engine != "sqlite" ? 1 : 0
  name   = "iris-db-${var.environment}"
  vpc_id = var.vpc_id

  ingress {
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = []
    description     = "IRIS API service → DB"
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(var.tags, { Name = "iris-db-${var.environment}" })
}
