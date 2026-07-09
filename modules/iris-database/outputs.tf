# Copyright 2024-2025 Gilbert Martin / IRIS Security, Inc.
# All Rights Reserved.

output "db_endpoint" {
  value = try(aws_db_instance.iris[0].endpoint, "")
}

output "db_name" {
  value = "iris_${replace(var.organization_name, "-", "_")}"
}

output "aurora_endpoint" {
  value = try(aws_rds_cluster.iris_aurora[0].endpoint, "")
}
