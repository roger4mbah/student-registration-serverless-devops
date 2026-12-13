
# EKS Observability – Loki, Alloy, and Grafana

## Overview

The Student Registration platform uses Grafana Alloy, Loki, and Grafana
to collect, aggregate, and visualize application logs from its Amazon EKS
cluster.

This log aggregation pipeline complements the existing Prometheus-based
metrics monitoring stack.

The implementation demonstrates Kubernetes log collection, centralized
log aggregation, LogQL querying, and Grafana dashboard development.

## Architecture

```text
                  Amazon EKS Cluster
                  (3 worker nodes)
                         |
          +--------------+--------------+
          |              |              |
          v              v              v
       Alloy            Alloy          Alloy
       Agent            Agent          Agent
          |              |              |
          +--------------+--------------+
                         |
                         | Loki Push API
                         v
                   Loki Gateway
                         |
                         v
                    Loki Backend
                         |
                         | LogQL queries
                         v
                       Grafana
                         |
                         v
              Observability Dashboard
```

## Components

| Component | Namespace | Purpose |
|---|---|---|
| Grafana Alloy | `alloy` | Discovers Kubernetes pods and collects their logs |
| Loki | `loki` | Stores and queries centralized log streams |
| Loki Gateway | `loki` | Handles log ingestion and query requests |
| Grafana | `monitoring` | Visualizes logs and metrics |
| Prometheus | `monitoring` | Collects Kubernetes and application metrics |

## Helm Deployments

The observability stack is deployed using Helm.

| Release | Namespace | Chart version | Application version |
|---|---|---:|---:|
| `loki` | `loki` | 7.7.0 | 3.6.20 |
| `alloy` | `alloy` | 1.16.1 | 1.22.1 |
| `monitoring` | `monitoring` | 96.2.1 | 0.95.2 |

## Grafana Alloy Configuration

Grafana Alloy runs as a Kubernetes DaemonSet.

Three Alloy agents run across the three EKS worker nodes. Each agent
discovers Kubernetes pods and collects logs from pods scheduled on its
own node.

The node name is provided through the Kubernetes Downward API:

```yaml
extraEnv:
  - name: NODE_NAME
    valueFrom:
      fieldRef:
        fieldPath: spec.nodeName
```

The Alloy configuration uses Kubernetes service discovery and relabeling
to select pods running on the local node.

```hcl
logging {
  level  = "info"
  format = "logfmt"
}

discovery.kubernetes "pods" {
  role = "pod"
}

discovery.relabel "local_pods" {
  targets = discovery.kubernetes.pods.targets

  rule {
    source_labels = ["__meta_kubernetes_pod_node_name"]
    regex         = sys.env("NODE_NAME")
    action        = "keep"
  }
}

loki.source.kubernetes "pods" {
  targets    = discovery.relabel.local_pods.output
  forward_to = [loki.write.default.receiver]
}

loki.write "default" {
  endpoint {
    url = "http://loki-gateway.loki.svc.cluster.local/loki/api/v1/push"
  }
}
```

This configuration forwards discovered Kubernetes pod logs to Loki
through its internal gateway service.

## Loki Configuration

Loki runs in SingleBinary mode with one replica.

| Setting | Configuration |
|---|---|
| Deployment mode | SingleBinary |
| Replicas | 1 |
| Storage backend | Filesystem |
| Persistent volume | 10 GiB |
| Storage class | gp3 |
| Retention period | 168 hours (7 days) |
| Authentication | Disabled |
| Loki gateway | Enabled |

Loki uses persistent EBS-backed storage to retain log data across pod
restarts.

The Loki gateway provides the internal Kubernetes endpoint used by Alloy
for log ingestion and Grafana for log queries.

The ingestion endpoint is:

```text
http://loki-gateway.loki.svc.cluster.local/loki/api/v1/push
```

The Grafana Loki data source URL is:

```text
http://loki-gateway.loki.svc.cluster.local/
```

## Grafana Integration

Grafana is deployed through the existing kube-prometheus-stack Helm
release in the `monitoring` namespace.

A Loki data source was configured in Grafana using the internal Loki
gateway endpoint.

This allows Grafana to query centralized Kubernetes logs alongside
existing Prometheus metrics.

## Observability Dashboard

A Grafana dashboard was created and validated with four panels.

### 1. Frontend Requests (Last 5 Minutes)

Displays the number of frontend log entries received during the previous
five minutes.

```logql
sum(count_over_time({instance=~".*frontend.*"}[5m]))
```

### 2. HTTP 4xx Errors (Last 5 Minutes)

Counts frontend HTTP client errors.

```logql
sum(
  count_over_time(
    {instance=~".*frontend.*"}
    | regexp `HTTP/[0-9.]+\" (?P<status>[0-9]{3})`
    | status =~ "4[0-9][0-9]"
    [5m]
  )
)
```

### 3. HTTP 5xx Errors (Last 5 Minutes)

Counts frontend HTTP server errors.

```logql
sum(
  count_over_time(
    {instance=~".*frontend.*"}
    | regexp `HTTP/[0-9.]+\" (?P<status>[0-9]{3})`
    | status =~ "5[0-9][0-9]"
    [5m]
  )
)
```

### 4. Frontend Live Access Logs

Displays frontend log entries as they arrive.

```logql
{instance=~".*frontend.*"}
```

## Validation and Testing

The logging pipeline was validated end to end.

Validation included:

- Confirming all three Alloy DaemonSet pods were running.
- Confirming Loki and its gateway were healthy.
- Confirming Loki exposed log labels and returned query results.
- Connecting Grafana to Loki successfully.
- Confirming frontend access logs appeared in Grafana.
- Generating frontend HTTP requests and observing updated log counts.
- Verifying HTTP status codes in collected access logs.

The end-to-end flow was verified:

```text
Frontend Pods
     |
     v
Grafana Alloy
     |
     v
Loki Gateway
     |
     v
Loki Backend
     |
     v
Grafana Dashboard
```

## Operational Commands

Set the EKS Kubernetes context:

```bash
KCTX=arn:aws:eks:us-east-1:118592773206:cluster/student-registration-eks
```

Check Alloy DaemonSet status:

```bash
kubectl --context "$KCTX" get daemonset -n alloy
```

Check Alloy pods:

```bash
kubectl --context "$KCTX" get pods -n alloy -o wide
```

Check Loki pods and services:

```bash
kubectl --context "$KCTX" get pods,svc -n loki
```

Check Helm releases:

```bash
helm --kube-context "$KCTX" list -A
```

Inspect Loki Helm values:

```bash
helm --kube-context "$KCTX" get values loki -n loki
```

Inspect Alloy Helm values:

```bash
helm --kube-context "$KCTX" get values alloy -n alloy
```

View Alloy logs:

```bash
kubectl --context "$KCTX" logs -n alloy \
  -l app.kubernetes.io/name=alloy --tail=50
```

View Loki logs:

```bash
kubectl --context "$KCTX" logs -n loki loki-0 \
  -c loki --tail=50
```

## Storage and Retention

Loki uses a 10 GiB gp3 EBS-backed persistent volume.

Log retention is configured for seven days (168 hours).

The Loki StatefulSet is configured to retain its persistent volume
claims when scaled down or deleted. However, the underlying gp3
StorageClass has a `Delete` reclaim policy. Manually deleting the
persistent volume claim can therefore result in deletion of its
associated EBS volume.

Review storage resources carefully before performing cleanup.

## Security Considerations

Loki authentication is disabled in the current deployment.

The Loki gateway and backend are intended for internal cluster use.
They should not be exposed publicly without implementing appropriate
authentication, authorization, and network controls.

Alloy uses Kubernetes discovery and the permissions granted through
its service account and RBAC configuration.

## Cost Considerations

The observability stack consumes EKS worker-node resources and
persistent EBS storage.

The current deployment uses:

- Three Alloy agents, one per worker node.
- One Loki SingleBinary replica.
- One 10 GiB gp3 persistent volume.
- The existing Grafana and Prometheus deployment.

Monitor storage growth and cluster resource utilization as log volume
increases.

## Current Limitations and Future Improvements

The current implementation provides centralized Kubernetes pod logging
and Grafana visualization.

Potential future improvements include:

- Store sanitized Loki and Alloy Helm values in version control.
- Introduce S3-backed Loki storage for longer-term retention.
- Add alerting for frontend HTTP 5xx errors.
- Add application-specific log labels and structured logging.
- Configure authentication and authorization before any external
  Loki access.
- Review retention and storage capacity as application traffic grows.

The deployed Loki and Alloy Helm values are currently maintained in the
cluster rather than as dedicated version-controlled values files in
this repository.
