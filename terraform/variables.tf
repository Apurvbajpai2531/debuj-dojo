variable "kubeconfig_path" {
  type        = string
  default     = "~/.kube/config"
  description = "Path to your kubeconfig file"
}

variable "kube_context" {
  type        = string
  default     = "kind-dojo"
  description = "Kubectl context name (see: kubectl config current-context)"
}

variable "namespace" {
  type        = string
  default     = "dojo-tf" # differs from the existing "dojo" namespace to avoid conflicts
  description = "Namespace to create"
}

variable "image" {
  type        = string
  default     = "apurv25/debug-dojo:latest"
  description = "Container image to run"
}

variable "groq_api_key" {
  type        = string
  sensitive   = true # shown as "(sensitive value)" in plan and output
  default     = ""
  description = "Groq API key (pass via TF_VAR_groq_api_key, never commit it)"
}

variable "groq_model" {
  type        = string
  default     = "openai/gpt-oss-120b"
  description = "Groq model used by the AI features"
}

variable "replicas" {
  type        = number
  default     = 1
  description = "Keep this at 1: app data lives in a single JSON file"
}

variable "host_path" {
  type        = string
  default     = "/mnt/data/dojo-tf"
  description = "Folder inside the kind node used for persistent data"
}

variable "pv_size" {
  type        = string
  default     = "2Gi"
  description = "PersistentVolume capacity"
}

variable "pvc_size" {
  type        = string
  default     = "1Gi"
  description = "PersistentVolumeClaim request"
}

variable "fix_permissions" {
  type        = bool
  default     = true
  description = "Run an init container that makes /app/data writable by the app user"
}
