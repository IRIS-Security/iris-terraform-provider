output "bucket_name" {
  value = google_storage_bucket.iris_vault.name
}

output "bucket_url" {
  value = google_storage_bucket.iris_vault.url
}

output "kms_key_id" {
  value = google_kms_crypto_key.iris_vault.id
}

output "service_account_email" {
  value = google_service_account.iris_vault.email
}
