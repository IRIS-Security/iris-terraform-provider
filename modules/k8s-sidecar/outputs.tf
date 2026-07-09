output "webhook_url" {
  value = "https://iris-webhook-service.iris-system.svc/mutate"
}

output "namespace" {
  value = kubernetes_namespace.iris_system.metadata[0].name
}

output "controller_image" {
  value = "ghcr.io/IRIS-Security/iris-controller:${var.iris_version}"
}

output "ca_bundle" {
  value     = base64encode(tls_self_signed_cert.iris_webhook.cert_pem)
  sensitive = true
}
