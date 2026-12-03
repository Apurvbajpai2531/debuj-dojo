# A PersistentVolume is cluster-wide (it does not live inside a namespace).
resource "kubernetes_persistent_volume_v1" "pv" {
  metadata {
    name = "${var.namespace}-pv"
  }

  spec {
    capacity = {
      storage = var.pv_size
    }
    access_modes                     = ["ReadWriteOnce"]
    persistent_volume_reclaim_policy = "Retain"
    storage_class_name               = "manual"

    persistent_volume_source {
      host_path {
        path = var.host_path
        type = "DirectoryOrCreate"
      }
    }
  }
}

resource "kubernetes_persistent_volume_claim_v1" "pvc" {
  metadata {
    name      = "dojo-pvc"
    namespace = kubernetes_namespace_v1.ns.metadata[0].name
  }

  spec {
    access_modes       = ["ReadWriteOnce"]
    storage_class_name = "manual"
    volume_name        = kubernetes_persistent_volume_v1.pv.metadata[0].name

    resources {
      requests = {
        storage = var.pvc_size
      }
    }
  }

  wait_until_bound = false
}
