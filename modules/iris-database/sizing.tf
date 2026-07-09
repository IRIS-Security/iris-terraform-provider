# Copyright 2024-2025 Gilbert Martin / IRIS Security, Inc.
# All Rights Reserved.

locals {
  size_profiles = {
    demo = {
      db_engine             = "sqlite"
      db_instance_class     = null
      db_multi_az           = false
      db_storage_gb         = null
      backup_retention_days = 0
    }
    small = {
      db_engine             = "postgres"
      db_instance_class     = "db.t3.micro"
      db_multi_az           = false
      db_storage_gb         = 20
      backup_retention_days = 7
    }
    medium = {
      db_engine             = "postgres"
      db_instance_class     = "db.t3.medium"
      db_multi_az           = true
      db_storage_gb         = 100
      backup_retention_days = 30
    }
    large = {
      db_engine             = "postgres"
      db_instance_class     = "db.m5.large"
      db_multi_az           = true
      db_storage_gb         = 500
      backup_retention_days = 90
    }
    enterprise = {
      db_engine             = "aurora"
      db_instance_class     = "db.r6g.large"
      db_multi_az           = true
      db_storage_gb         = -1
      backup_retention_days = 2555
    }
  }

  size = local.size_profiles[var.size]

  size_db_engine             = local.size.db_engine
  size_db_instance_class     = local.size.db_instance_class
  size_db_multi_az           = local.size.db_multi_az
  size_db_storage_gb         = local.size.db_storage_gb
  size_backup_retention_days = local.size.backup_retention_days
}
