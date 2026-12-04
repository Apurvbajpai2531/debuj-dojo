#!/bin/bash
# Usage: ./install.sh metrics | tracing | argocd | app | ports | all | remove
set -e
cd "$(dirname "$0")"

need() { command -v "$1" >/dev/null 2>&1 || { echo "$1 is not installed"; exit 1; }; }
need kubectl
need helm

case "$1" in
  metrics)   # Prometheus + Alertmanager + Grafana + alerts + dashboard
    helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
    helm repo update
    helm upgrade --install kps prometheus-community/kube-prometheus-stack \
      -n monitoring --create-namespace -f prometheus/values.yaml --wait --timeout 10m
    kubectl apply -f prometheus/rules.yaml -f grafana/dashboard-dojo.yaml
    ;;

  tracing)   # Jaeger + OpenTelemetry Collector
    helm repo add open-telemetry https://open-telemetry.github.io/opentelemetry-helm-charts
    helm repo update
    kubectl create namespace observability --dry-run=client -o yaml | kubectl apply -f -
    kubectl apply -f otel/jaeger.yaml
    helm upgrade --install otel open-telemetry/opentelemetry-collector \
      -n observability -f otel/collector-values.yaml --wait --timeout 5m
    kubectl apply -f prometheus/servicemonitor-otel.yaml
    ;;

  argocd)    # ArgoCD + metrics scraping
    kubectl create namespace argocd --dry-run=client -o yaml | kubectl apply -f -
    kubectl apply -n argocd --server-side --force-conflicts \
      -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
    kubectl -n argocd rollout status deployment/argocd-server --timeout=300s
    kubectl apply -f prometheus/servicemonitor-argocd.yaml
    echo "ArgoCD admin password:"
    kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d; echo
    ;;

  app)       # Send the app's traces and metrics to the collector
    NS="${NS:-dojo-tf}"
    KIND_CLUSTER="${KIND_CLUSTER:-dojo}"
    docker build -f app/Dockerfile.otel -t apurv25/debug-dojo:otel app
    kind load docker-image apurv25/debug-dojo:otel --name "$KIND_CLUSTER"
    kubectl -n "$NS" set image deployment/dojo-deployment debug-dojo=apurv25/debug-dojo:otel
    kubectl -n "$NS" set env deployment/dojo-deployment \
      OTEL_SERVICE_NAME=debug-dojo \
      OTEL_EXPORTER_OTLP_ENDPOINT=http://otel-collector.observability.svc.cluster.local:4318 \
      OTEL_EXPORTER_OTLP_PROTOCOL=http/protobuf \
      OTEL_TRACES_EXPORTER=otlp \
      OTEL_METRICS_EXPORTER=otlp \
      OTEL_LOGS_EXPORTER=none \
      OTEL_METRIC_EXPORT_INTERVAL=15000
    kubectl -n "$NS" rollout status deployment/dojo-deployment --timeout=180s
    ;;

  ports)
    echo "Grafana:    kubectl -n monitoring port-forward svc/kps-grafana 3300:80                                 -> http://localhost:3300  (admin / admin)"
    echo "Prometheus: kubectl -n monitoring port-forward svc/kps-kube-prometheus-stack-prometheus 9090:9090     -> http://localhost:9090"
    echo "Jaeger:     kubectl -n observability port-forward svc/jaeger 16686:16686                              -> http://localhost:16686"
    echo "ArgoCD:     kubectl -n argocd port-forward svc/argocd-server 8080:443                                 -> https://localhost:8080 (admin)"
    ;;

  all)
    "$0" metrics
    "$0" tracing
    "$0" argocd
    "$0" app
    "$0" ports
    ;;

  remove)
    helm -n observability uninstall otel || true
    helm -n monitoring uninstall kps || true
    kubectl delete namespace observability monitoring argocd --ignore-not-found
    ;;

  *)
    echo "Usage: ./install.sh metrics | tracing | argocd | app | ports | all | remove"
    ;;
esac
