resource "kubernetes_secret_v1" "groq" {
  metadata {
    name      = "debug-dojo-secret"
    namespace = kubernetes_namespace_v1.ns.metadata[0].name
  }

  data = {
    GROQ_API_KEY = var.groq_api_key
  }
}
