
# AWS EKS Deployment – Student Registration Platform

## Overview

This project deploys a containerized student registration frontend to Amazon EKS and integrates it with an existing AWS serverless backend.

It demonstrates infrastructure provisioning with Terraform, Kubernetes workload management, Helm-based application deployment, AWS Load Balancer Controller integration, autoscaling, persistent storage, and Kubernetes monitoring.

## Architecture

| Component | Implementation |
|---|---|
| Container orchestration | Amazon EKS, Kubernetes 1.37 |
| Worker nodes | Three `m7i.large` On-Demand instances across three Availability Zones |
| Infrastructure as Code | Terraform |
| Networking | Dedicated VPC with public and private subnets |
| Application packaging | Helm |
| Container registry | GitHub Container Registry (GHCR) |
| External access | Internet-facing AWS Application Load Balancer |
| Ingress | AWS Load Balancer Controller |
| Autoscaling | Kubernetes Horizontal Pod Autoscaler |
| Metrics | Kubernetes Metrics Server |
| Monitoring | Prometheus and Grafana |
| Persistent storage | Amazon EBS CSI Driver with encrypted gp3 volumes |
| Application backend | API Gateway, AWS Lambda, and Amazon DynamoDB |

## Infrastructure

The EKS infrastructure is managed separately from the existing serverless Terraform configuration under `terraform-eks/`.

The cluster includes:

- Three Availability Zones.
- Three managed worker nodes.
- Encrypted worker-node root volumes.
- IMDSv2 enforcement.
- EKS Pod Identity for AWS Load Balancer Controller permissions.
- Restricted public API endpoint access and private endpoint access.
- CloudWatch control-plane logging.

The existing serverless backend remains managed independently through `terraform/`.

## Frontend Deployment

The frontend is deployed using the Helm chart:

`helm/student-registration-frontend`

The EKS deployment uses:

- GHCR images tagged with their Git commit SHA.
- Two frontend replicas under normal operating conditions.
- A Kubernetes ClusterIP service.
- Rolling updates with zero planned unavailable replicas.
- Readiness and liveness probes.
- Container resource requests and limits.
- Runtime API endpoint configuration through a Kubernetes ConfigMap.

The frontend workload runs in the `default` namespace.

The Kubernetes Deployment and Service are:

- Deployment: `frontend-runtime-config`
- Service: `frontend-runtime-config`

## External Traffic and Ingress

The AWS Load Balancer Controller provisions an internet-facing Application Load Balancer from:

`kubernetes/ingress/frontend-ingress.yaml`

The Ingress configuration uses:

- ALB scheme: internet-facing.
- Target type: IP.
- HTTP listener on port 80.
- Health-check path: `/health`.
- Expected health-check response: HTTP 200.

The ALB forwards requests to the frontend service and its Kubernetes pods.

HTTPS with an ACM certificate and a custom domain remains a future improvement.

## Autoscaling

The Horizontal Pod Autoscaler adjusts frontend replicas based on CPU utilization.

| Setting | Value |
|---|---:|
| Minimum replicas | 2 |
| Maximum replicas | 5 |
| CPU utilization target | 60% |
| Normal replica count | 2 |

### Metrics Server

Metrics Server was deployed through Helm to provide resource metrics to the Kubernetes Metrics API.

Configuration:

- Helm chart: `metrics-server/metrics-server`
- Chart version: `3.14.0`
- Application version: `0.9.0`
- Replicas: 2
- APIService: `v1beta1.metrics.k8s.io`

The Metrics API was verified as available, and `kubectl top nodes` and `kubectl top pods` returned resource utilization.

### HPA load test

The EKS frontend HPA was tested using a temporary load-generation pod.

The observed scaling sequence was:

| Test stage | Frontend replicas |
|---|---:|
| Initial | 2 |
| Increased CPU demand | 3 |
| Continued CPU demand | 4 |
| Load removed and utilization decreased | 2 |

The HPA reported valid CPU metrics and successfully scaled both up and down. The temporary load-generation pod was removed after testing.

## Monitoring: Prometheus and Grafana

The EKS cluster runs `kube-prometheus-stack` in the `monitoring` namespace.

Deployment configuration is maintained in:

`kubernetes/monitoring/eks-values.yaml`

Configuration highlights:

| Component | Configuration |
|---|---|
| Helm chart | kube-prometheus-stack 96.2.1 |
| Prometheus replicas | 1 |
| Prometheus retention | 1 day |
| Prometheus storage | 2 GiB gp3 |
| Prometheus CPU request | 500m |
| Prometheus memory request | 1 GiB |
| Grafana replicas | 1 |
| Grafana storage | 1 GiB gp3 |
| Grafana service | ClusterIP |
| Grafana ingress | Disabled |
| Node Exporter | Enabled |
| kube-state-metrics | Enabled |
| Alertmanager | Enabled |

Prometheus collects cluster and Kubernetes workload metrics. Grafana provides dashboards for monitoring infrastructure and application performance.

Grafana is intentionally exposed through a local port-forward rather than a second public load balancer.

### Access Grafana

Retrieve the administrator username:

```bash
kubectl get secret monitoring-grafana -n monitoring \
  -o jsonpath='{.data.admin-user}' | base64 -d
echo
```

Retrieve the administrator password:

```bash
kubectl get secret monitoring-grafana -n monitoring \
  -o jsonpath='{.data.admin-password}' | base64 -d
echo
```

Start the port-forward:

```bash
kubectl port-forward -n monitoring svc/monitoring-grafana 3000:80
```

Open:

`http://localhost:3000`

## Persistent Storage

The AWS EBS CSI Driver is installed as an EKS add-on and uses EKS Pod Identity for AWS permissions.

The `gp3` StorageClass provides:

- Encrypted EBS volumes.
- `WaitForFirstConsumer` volume binding.
- `ReadWriteOnce` access.
- Volume expansion.
- `Delete` reclaim policy.

Prometheus and Grafana use persistent gp3 volumes.

The existing `gp2` StorageClass remains unchanged.

## Backend Integration

The frontend communicates with the existing API Gateway HTTP API.

The backend continues to use:

- API Gateway for HTTP API access.
- AWS Lambda for application operations.
- Amazon DynamoDB for student records.
- API Gateway CORS configuration to allow the deployed frontend origin.

The serverless backend is maintained independently from the EKS application infrastructure.

## Validation

The deployment and supporting components were validated through:

- EKS node readiness checks.
- Frontend pod readiness and restart checks.
- Deployment rollout verification.
- Metrics Server API availability.
- Node and pod resource metrics.
- HPA metric availability.
- HPA CPU load testing and scale-up/scale-down verification.
- AWS Load Balancer Controller readiness.
- ALB Ingress provisioning.
- ALB target-group health checks.
- HTTP responses from the public ALB endpoint.
- Prometheus and Grafana pod readiness.
- Prometheus and Grafana persistent volume claims.
- Browser-based student registration and student listing.

The application was confirmed working end to end: users can register new students and retrieve the student list through the deployed frontend.

## Operational Commands

Run these commands with the EKS context selected.

Check AWS identity:

```bash
aws sts get-caller-identity --profile terraform-user
```

Check Kubernetes context:

```bash
kubectl config current-context
```

Check nodes:

```bash
kubectl get nodes -o wide
kubectl top nodes
```

Check frontend workload:

```bash
kubectl get deployment frontend-runtime-config -n default
kubectl get pods -n default -o wide
kubectl get svc frontend-runtime-config -n default
```

Check frontend resource utilization:

```bash
kubectl top pods -n default
```

Check autoscaling:

```bash
kubectl get hpa -n default
kubectl describe hpa -n default
```

Check Ingress:

```bash
kubectl get ingress -n default
```

Check monitoring:

```bash
kubectl get pods -n monitoring
kubectl get pvc -n monitoring
kubectl get svc -n monitoring
```

Check Metrics Server:

```bash
kubectl get apiservice v1beta1.metrics.k8s.io
kubectl top nodes
```

Check EBS CSI:

```bash
kubectl get pods -n kube-system | grep ebs
kubectl get storageclass
kubectl get csidrivers
```

## Cost and Lifecycle Considerations

The EKS environment uses paid AWS resources, including:

- The EKS control plane.
- Three EC2 worker nodes.
- An internet-facing Application Load Balancer.
- EBS persistent volumes.
- Supporting networking and monitoring services.

Prometheus retention is limited to one day, and monitoring storage is deliberately kept small for the lab environment.

The environment is intended for controlled deployment and testing. Review AWS resources and ongoing charges when the environment is not in use.

The EKS infrastructure is managed independently from the serverless backend. Any teardown must preserve the existing serverless resources unless their removal is explicitly intended.

Before removing the AWS Load Balancer Controller, remove the Kubernetes Ingress and verify that its associated ALB has been cleaned up.

Do not run Terraform destroy or other AWS resource-removal commands without reviewing the planned changes and explicitly approving the operation.

## Current Limitations and Future Improvements

- Configure HTTPS using a domain name and AWS Certificate Manager.
- Validate and capture the final Grafana dashboard panels.
- Complete EKS centralized log collection and alerting.
- Add repeatable deployment and teardown automation with safeguards.
- Evaluate private worker-node networking and associated NAT or VPC endpoint costs.
- Review resource sizing and AWS costs for longer-running environments.
