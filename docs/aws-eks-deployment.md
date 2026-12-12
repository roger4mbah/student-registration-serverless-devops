# AWS EKS Deployment – Student Registration Platform

## Overview

This project deploys a containerized student registration frontend to Amazon EKS and integrates it with an existing AWS serverless backend.

The deployment demonstrates infrastructure provisioning with Terraform, Kubernetes workload management, Helm-based application deployment, AWS Load Balancer Controller integration, and end-to-end application connectivity.

## Architecture

- **Container orchestration:** Amazon EKS, Kubernetes 1.37
- **Worker nodes:** Three `m7i.large` On-Demand instances distributed across three Availability Zones
- **Infrastructure as Code:** Terraform, using the AWS VPC and EKS modules
- **Networking:** Dedicated VPC with public and private subnets across three Availability Zones
- **Application packaging:** Helm
- **Container registry:** GitHub Container Registry (GHCR)
- **External access:** Internet-facing AWS Application Load Balancer
- **Ingress integration:** AWS Load Balancer Controller
- **Autoscaling:** Kubernetes Horizontal Pod Autoscaler
- **Application backend:** Amazon API Gateway, AWS Lambda, and Amazon DynamoDB

## Deployment Details

### EKS infrastructure

The EKS infrastructure is provisioned separately from the existing serverless Terraform configuration under `terraform-eks/`.

The cluster uses:
- Three Availability Zones.
- Three managed worker nodes.
- Encrypted worker-node root volumes.
- IMDSv2 enforcement.
- EKS Pod Identity for AWS Load Balancer Controller permissions.
- Restricted public API endpoint access and private endpoint access.
- CloudWatch control-plane logging.

### Frontend deployment

The frontend is deployed using the existing Helm chart:

`helm/student-registration-frontend`

The EKS deployment uses:
- A GHCR image tagged with its Git commit SHA.
- Two running frontend replicas.
- Kubernetes ClusterIP service.
- Rolling updates with zero planned unavailable replicas.
- Readiness and liveness probes.
- Container resource requests and limits.
- Runtime API endpoint configuration through a Kubernetes ConfigMap.

### Autoscaling

The Horizontal Pod Autoscaler targets CPU utilization of 60%.

| Setting | Value |
|---|---:|
| Minimum replicas | 2 |
| Maximum replicas | 5 |
| CPU utilization target | 60% |
| Current replicas | 2 |

### External traffic

The AWS Load Balancer Controller provisions an internet-facing Application Load Balancer from the Kubernetes Ingress resource.

The ALB forwards HTTP traffic to the frontend pods using IP targets and checks application health through `/health`.

### Backend integration

The frontend communicates with the existing API Gateway HTTP API.

The backend continues to use:
- AWS Lambda for application operations.
- Amazon DynamoDB for student records.
- API Gateway CORS configuration to allow the deployed frontend origin.

The existing serverless backend remains managed independently through `terraform/`.

## Validation

The deployment was validated through:

- Kubernetes node readiness checks.
- Frontend pod readiness and restart checks.
- Deployment rollout verification.
- Node and pod resource metrics.
- HPA metric availability.
- ALB Ingress provisioning.
- ALB target-group health checks.
- HTTP responses from the public ALB endpoint.
- Browser-based student registration and student listing.

The application was confirmed working end to end: users can register new students and retrieve the student list through the deployed frontend.

## Operational Commands

Check cluster nodes:

```bash
kubectl get nodes -o wide
```

Check frontend pods:

```bash
kubectl get pods -n student-registration -o wide
```

Check resource utilization:

```bash
kubectl top nodes
kubectl top pods -n student-registration
```

Check deployment rollout:

```bash
kubectl rollout status deployment/student-registration-frontend-eks \
  -n student-registration
```

Check autoscaling:

```bash
kubectl get hpa -n student-registration
```

Check Ingress:

```bash
kubectl get ingress -n student-registration
```

## Cost and Lifecycle Considerations

The EKS environment uses paid AWS resources, including the EKS control plane, three EC2 worker nodes, an Application Load Balancer, and supporting services.

The environment is intended for controlled deployment and testing. Resources should be reviewed and removed when no longer needed to avoid unnecessary charges.

The EKS infrastructure is managed independently from the serverless backend. Any teardown must preserve the existing serverless resources unless their removal is explicitly intended.

The Kubernetes Ingress should be removed before uninstalling the AWS Load Balancer Controller so that the controller can clean up the associated load balancer resources.

## Current Limitations and Future Improvements

- Configure HTTPS using a domain name and AWS Certificate Manager.
- Add EKS-specific application and infrastructure monitoring.
- Review alerting and centralized log collection for the EKS environment.
- Add repeatable deployment and teardown automation with appropriate safeguards.
- Evaluate private worker-node networking and associated NAT or VPC endpoint costs.
