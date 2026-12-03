output "namespace" {
  value = kubernetes_namespace_v1.ns.metadata[0].name
}

output "open_app" {
  value       = "kubectl -n ${var.namespace} port-forward svc/debug-dojo 3001:80   ->  http://localhost:3001"
  description = "Run this command to open the app"
}
