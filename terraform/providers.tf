# Tells Terraform which cluster to talk to.
provider "kubernetes" {
  config_path    = var.kubeconfig_path
  config_context = var.kube_context
}
