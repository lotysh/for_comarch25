# Local Kubernetes monitoring

A small local Kubernetes cluster using kind, with Prometheus and Grafana. The
monitoring chart installs metrics exporters, a Prometheus data source, and
ready-made Kubernetes dashboards.

## Requirements

- Docker installed and running, with enough free memory and disk for the node
  and monitoring containers.
- Terraform 1.9 or newer and `kubectl`.
- Internet access for the first download of providers, chart, and images.

You do not need to install the kind or Helm command-line tools.

## Deploy

From this repository:

```sh
cd /Users/ivanlotysh/TEMABIT/for_comarch25
terraform init
terraform apply
```

Confirm the plan with `yes`. The first run can take several minutes while Docker
pulls images. Terraform creates one kind node and installs the monitoring stack.
It writes a separate `.kubeconfig`, leaving your current kubectl context alone.

Check that the node and monitoring pods are ready:

```sh
kubectl --kubeconfig .kubeconfig get nodes
kubectl --kubeconfig .kubeconfig -n monitoring get pods
```

The node should be `Ready`, and the Grafana, Prometheus, operator, kube-state-metrics,
and node-exporter pods should be `Running` and ready. Give them a few minutes
after the first deployment.

## Start Grafana

In a terminal, from the repository directory, run:

```sh
kubectl --kubeconfig .kubeconfig -n monitoring port-forward svc/monitoring-grafana 3000:80
```

**Keep this terminal open** while using Grafana. Open [http://localhost:3000](http://localhost:3000).
The initial username and password are both `admin`. If you change the password,
use the new one on later logins. These defaults are for local use only.

If the page says the connection was refused, start the port-forward again and
refresh the page. If port 3000 is already in use, use another local port:

```sh
kubectl --kubeconfig .kubeconfig -n monitoring port-forward svc/monitoring-grafana 3001:80
```

Then open [http://localhost:3001](http://localhost:3001). Press `Ctrl+C` in the
port-forward terminal to stop it; this does not stop the cluster.

## Dashboards

The chart automatically provisions dashboards on deployment; there is no need
to import them manually. In Grafana, open **Dashboards** from the menu and
search for one of these:

- **Kubernetes / Compute Resources / Cluster** — cluster CPU and memory.
- **Kubernetes / Compute Resources / Node (Pods)** — resource use by node and pod.
- **Kubernetes / Compute Resources / Namespace (Pods)** — pod resource use by namespace.
- **Kubernetes / Compute Resources / Pod** — CPU and memory for a selected pod.
- **Kubernetes / Networking / Cluster** — cluster network traffic.
- **Node Exporter / Nodes** — node CPU, memory, disk, and network metrics.
- **Prometheus / Overview** — Prometheus health and collection.

Select a namespace, node, or pod where the dashboard asks for one. Allow a few
minutes after startup for Prometheus to scrape targets and graphs to populate.
Some control-plane dashboards may have no data on kind because its components do
not expose every metrics endpoint to Prometheus.

## Check metrics

In another terminal, from the repository directory, forward Prometheus:

```sh
kubectl --kubeconfig .kubeconfig -n monitoring port-forward svc/monitoring-kube-prometheus-prometheus 9090:9090
```

Keep that terminal open and run this in a separate terminal:

```sh
curl -G http://localhost:9090/api/v1/query --data-urlencode 'query=kube_node_info'
```

A non-empty `data.result` confirms that Prometheus has collected node metrics.
You can also open [http://localhost:9090/targets](http://localhost:9090/targets)
and check that `kube-state-metrics` and `node-exporter` targets are **UP**.
Press `Ctrl+C` in the Prometheus port-forward terminal when finished.

Prometheus keeps one day of metrics. Its data is ephemeral and is lost when the
cluster is deleted.

## Remove

From the repository directory:

```sh
terraform destroy
```

Confirm with `yes` to remove the monitoring release and local cluster.
