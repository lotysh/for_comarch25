terraform {
  required_version = ">= 1.9.0"
  required_providers {
    kind = {
      source  = "tehcyx/kind"
      version = "0.9.0"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "2.17.0"
    }
  }
}

provider "kind" {}

resource "kind_cluster" "local" {
  name            = "comarch"
  kubeconfig_path = pathexpand("${path.module}/.kubeconfig")
  wait_for_ready  = true

  kind_config {
    kind        = "Cluster"
    api_version = "kind.x-k8s.io/v1alpha4"
    node {
      role = "control-plane"
    }
  }
}

provider "helm" {
  kubernetes {
    host                   = kind_cluster.local.endpoint
    client_certificate     = kind_cluster.local.client_certificate
    client_key             = kind_cluster.local.client_key
    cluster_ca_certificate = kind_cluster.local.cluster_ca_certificate
  }
}

resource "helm_release" "monitoring" {
  name             = "monitoring"
  repository       = "https://prometheus-community.github.io/helm-charts"
  chart            = "kube-prometheus-stack"
  version          = "69.8.2"
  namespace        = "monitoring"
  create_namespace = true
  timeout          = 600

  values = [yamlencode({
    alertmanager = { enabled = false }
    grafana = {
      adminPassword            = "admin"
      defaultDashboardsEnabled = true
    }
    prometheus = { prometheusSpec = { retention = "1d" } }
  })]
}
