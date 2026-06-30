locals {
  bucket_name     = lower("iris-evidence-vault-${replace(var.organization_name, "_", "-")}-${var.environment}")
  keyring_name    = "iris-vault-keyring"
  crypto_key_name = "iris-vault-key"
}

resource "google_kms_key_ring" "iris_vault" {
  name     = local.keyring_name
  location = var.gcp_region
}

resource "google_kms_crypto_key" "iris_vault" {
  name     = local.crypto_key_name
  key_ring = google_kms_key_ring.iris_vault.id

  rotation_period = "7776000s"

  lifecycle {
    prevent_destroy = true
  }
}

resource "google_storage_bucket" "iris_vault" {
  name          = local.bucket_name
  location      = var.gcp_region
  force_destroy = false

  versioning {
    enabled = true
  }

  encryption {
    default_kms_key_name = google_kms_crypto_key.iris_vault.id
  }

  uniform_bucket_level_access = true

  retention_policy {
    is_locked        = var.lock_retention_policy
    retention_period = 94608000
  }

  lifecycle_rule {
    condition {
      age = 90
    }
    action {
      type          = "SetStorageClass"
      storage_class = "NEARLINE"
    }
  }

  lifecycle_rule {
    condition {
      age = 365
    }
    action {
      type          = "SetStorageClass"
      storage_class = "COLDLINE"
    }
  }
}

resource "google_logging_project_sink" "iris_vault" {
  name        = "iris-vault-audit-sink"
  destination = "storage.googleapis.com/${google_storage_bucket.iris_vault.name}"
  filter      = "resource.type=\"gcs_bucket\" AND resource.labels.bucket_name=\"${local.bucket_name}\""

  unique_writer_identity = true
}

resource "google_service_account" "iris_vault" {
  account_id   = "iris-evidence-vault"
  display_name = "IRIS Evidence Vault Service Account"
  description  = "Used by IRIS agents to write to the Evidence Vault"
}

resource "google_storage_bucket_iam_member" "iris_vault_writer" {
  bucket = google_storage_bucket.iris_vault.name
  role   = "roles/storage.objectCreator"
  member = "serviceAccount:${google_service_account.iris_vault.email}"
}
