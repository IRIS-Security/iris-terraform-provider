locals {
  webhook_ca_bundle = var.webhook_ca_bundle != "" ? var.webhook_ca_bundle : base64encode(tls_self_signed_cert.iris_webhook.cert_pem)
}

resource "kubernetes_namespace" "iris_system" {
  metadata {
    name = "iris-system"
    labels = {
      "app.kubernetes.io/managed-by" = "iris-terraform"
      "iris.io/system"               = "true"
    }
  }
}

resource "kubernetes_secret" "iris_license" {
  metadata {
    name      = "iris-license"
    namespace = kubernetes_namespace.iris_system.metadata[0].name
  }

  type = "Opaque"

  data = {
    license-key = var.iris_license_key
  }
}

resource "kubernetes_config_map" "iris_config" {
  metadata {
    name      = "iris-config"
    namespace = kubernetes_namespace.iris_system.metadata[0].name
  }

  data = {
    "iris.yaml" = yamlencode({
      environment     = var.environment
      organization    = var.organization_name
      log_level       = var.log_level
      vault_sync      = var.vault_sync_enabled
      vault_bucket    = var.vault_bucket_name
      governance_dir  = "/etc/iris/governance"
      compliance_tags = var.default_compliance_tags
    })
  }
}

resource "kubernetes_deployment" "iris_controller" {
  metadata {
    name      = "iris-controller"
    namespace = kubernetes_namespace.iris_system.metadata[0].name
    labels = {
      "app"                          = "iris-controller"
      "app.kubernetes.io/name"       = "iris-controller"
      "app.kubernetes.io/version"    = var.iris_version
      "app.kubernetes.io/managed-by" = "iris-terraform"
    }
  }

  spec {
    replicas = var.controller_replicas

    selector {
      match_labels = {
        app = "iris-controller"
      }
    }

    template {
      metadata {
        labels = {
          app = "iris-controller"
        }
        annotations = {
          "iris.io/inject" = "false"
        }
      }

      spec {
        service_account_name = kubernetes_service_account.iris_controller.metadata[0].name

        container {
          name  = "iris-controller"
          image = "ghcr.io/IRIS-Security/iris-controller:${var.iris_version}"

          port {
            container_port = 8443
            name             = "webhook"
          }

          port {
            container_port = 8080
            name             = "metrics"
          }

          port {
            container_port = 8081
            name             = "healthz"
          }

          env {
            name = "IRIS_LICENSE_KEY"
            value_from {
              secret_key_ref {
                name = kubernetes_secret.iris_license.metadata[0].name
                key  = "license-key"
              }
            }
          }

          env {
            name  = "IRIS_ENV"
            value = var.environment
          }

          volume_mount {
            name       = "iris-config"
            mount_path = "/etc/iris"
          }

          volume_mount {
            name       = "tls-certs"
            mount_path = "/etc/iris/tls"
            read_only  = true
          }

          resources {
            requests = {
              cpu    = "100m"
              memory = "128Mi"
            }
            limits = {
              cpu    = "500m"
              memory = "512Mi"
            }
          }

          liveness_probe {
            http_get {
              path = "/healthz"
              port = 8081
            }
            initial_delay_seconds = 15
            period_seconds        = 20
          }

          readiness_probe {
            http_get {
              path = "/readyz"
              port = 8081
            }
            initial_delay_seconds = 5
            period_seconds        = 10
          }
        }

        volume {
          name = "iris-config"
          config_map {
            name = kubernetes_config_map.iris_config.metadata[0].name
          }
        }

        volume {
          name = "tls-certs"
          secret {
            secret_name = kubernetes_secret.iris_tls.metadata[0].name
          }
        }
      }
    }
  }
}

resource "kubernetes_service" "iris_webhook" {
  metadata {
    name      = "iris-webhook-service"
    namespace = kubernetes_namespace.iris_system.metadata[0].name
  }

  spec {
    selector = {
      app = "iris-controller"
    }

    port {
      port        = 443
      target_port = 8443
      name        = "webhook"
    }
  }
}

resource "kubernetes_manifest" "iris_mutating_webhook" {
  manifest = {
    apiVersion = "admissionregistration.k8s.io/v1"
    kind       = "MutatingWebhookConfiguration"
    metadata = {
      name = "iris-sidecar-injector"
      labels = {
        "app.kubernetes.io/managed-by" = "iris-terraform"
      }
    }
    webhooks = [{
      name                    = "sidecar.iris.io"
      admissionReviewVersions = ["v1"]
      sideEffects             = "None"
      failurePolicy           = "Ignore"
      clientConfig = {
        service = {
          name      = "iris-webhook-service"
          namespace = "iris-system"
          path      = "/mutate"
        }
        caBundle = local.webhook_ca_bundle
      }
      rules = [{
        apiGroups   = [""]
        apiVersions = ["v1"]
        operations  = ["CREATE"]
        resources   = ["pods"]
      }]
      namespaceSelector = {
        matchExpressions = [{
          key      = "iris.io/inject"
          operator = "NotIn"
          values   = ["false", "disabled"]
        }]
      }
      objectSelector = {
        matchLabels = {
          "iris.io/inject" = "true"
        }
      }
    }]
  }
}

resource "kubernetes_service_account" "iris_controller" {
  metadata {
    name      = "iris-controller"
    namespace = kubernetes_namespace.iris_system.metadata[0].name
  }
}

resource "kubernetes_cluster_role" "iris_controller" {
  metadata {
    name = "iris-controller"
  }

  rule {
    api_groups = [""]
    resources  = ["pods", "namespaces", "configmaps", "secrets"]
    verbs      = ["get", "list", "watch"]
  }

  rule {
    api_groups = [""]
    resources  = ["events"]
    verbs      = ["create", "patch"]
  }
}

resource "kubernetes_cluster_role_binding" "iris_controller" {
  metadata {
    name = "iris-controller"
  }

  role_ref {
    api_group = "rbac.authorization.k8s.io"
    kind      = "ClusterRole"
    name      = kubernetes_cluster_role.iris_controller.metadata[0].name
  }

  subject {
    kind      = "ServiceAccount"
    name      = kubernetes_service_account.iris_controller.metadata[0].name
    namespace = kubernetes_namespace.iris_system.metadata[0].name
  }
}

resource "tls_private_key" "iris_webhook" {
  algorithm = "RSA"
  rsa_bits  = 2048
}

resource "tls_self_signed_cert" "iris_webhook" {
  private_key_pem = tls_private_key.iris_webhook.private_key_pem

  subject {
    common_name  = "iris-webhook-service.iris-system.svc"
    organization = var.organization_name
  }

  validity_period_hours = 8760

  allowed_uses = [
    "key_encipherment",
    "digital_signature",
    "server_auth",
  ]

  dns_names = [
    "iris-webhook-service",
    "iris-webhook-service.iris-system",
    "iris-webhook-service.iris-system.svc",
    "iris-webhook-service.iris-system.svc.cluster.local",
  ]
}

resource "kubernetes_secret" "iris_tls" {
  metadata {
    name      = "iris-tls"
    namespace = kubernetes_namespace.iris_system.metadata[0].name
  }

  type = "kubernetes.io/tls"

  data = {
    "tls.crt" = tls_self_signed_cert.iris_webhook.cert_pem
    "tls.key" = tls_private_key.iris_webhook.private_key_pem
  }
}
