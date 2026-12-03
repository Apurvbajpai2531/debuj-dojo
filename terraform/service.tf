resource "kubernetes_service_v1" "svc" {
  metadata {
    name      = "debug-dojo"
    namespace = kubernetes_namespace_v1.ns.metadata[0].name
  }

  spec {
    selector = local.labels
    type     = "ClusterIP"

    port {
      name        = "http"
      port        = 80
      target_port = 3000
    }
  }
}
