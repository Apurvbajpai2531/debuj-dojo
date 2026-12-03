resource "kubernetes_deployment_v1" "app" {
  metadata {
    name      = "dojo-deployment"
    namespace = kubernetes_namespace_v1.ns.metadata[0].name
    labels    = local.labels
  }

  spec {
    replicas = var.replicas

    strategy {
      type = "Recreate"
    }

    selector {
      match_labels = local.labels
    }

    template {
      metadata {
        labels = local.labels
      }

      spec {
        dynamic "init_container" {
          for_each = var.fix_permissions ? [1] : []
          content {
            name    = "fix-permissions"
            image   = "busybox:1.36"
            command = ["sh", "-c", "chown -R 1000:1000 /app/data"]

            security_context {
              run_as_user = 0
            }

            volume_mount {
              name       = "data"
              mount_path = "/app/data"
            }
          }
        }

        container {
          name              = local.app_name
          image             = var.image
          image_pull_policy = "IfNotPresent"

          port {
            container_port = 3000
          }

          env {
            name  = "DATA_FILE"
            value = "/app/data/db.json"
          }

          env {
            name  = "GROQ_MODEL"
            value = var.groq_model
          }

          env {
            name = "GROQ_API_KEY"
            value_from {
              secret_key_ref {
                name = kubernetes_secret_v1.groq.metadata[0].name
                key  = "GROQ_API_KEY"
              }
            }
          }

          security_context {
            run_as_user                = 1000
            run_as_non_root            = true
            allow_privilege_escalation = false
          }

          readiness_probe {
            tcp_socket {
              port = 3000
            }
            initial_delay_seconds = 3
            period_seconds        = 5
          }

          liveness_probe {
            tcp_socket {
              port = 3000
            }
            initial_delay_seconds = 10
            period_seconds        = 15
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

          volume_mount {
            name       = "data"
            mount_path = "/app/data"
          }
        }

        volume {
          name = "data"
          persistent_volume_claim {
            claim_name = kubernetes_persistent_volume_claim_v1.pvc.metadata[0].name
          }
        }
      }
    }
  }
}
