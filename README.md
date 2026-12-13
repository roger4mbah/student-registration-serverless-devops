# Student Registration – Serverless DevOps Project

A hands-on AWS and DevOps engineering project demonstrating serverless application development, Infrastructure as Code, containerization, Kubernetes, CI/CD, DevSecOps, monitoring, and observability.

The project modernizes a student registration application and brings together AWS serverless services and a locally operated Kubernetes environment.

## 1. Project Overview

The application provides a student registration portal with the ability to:

- Register students through a web interface.
- Retrieve and display registered students.
- Store registration records in Amazon DynamoDB.
- Expose application functionality through Amazon API Gateway and AWS Lambda.

The project also demonstrates practical DevOps engineering practices, including Terraform-managed infrastructure, container image hardening, Kubernetes deployments, automated testing, and security scanning.

## 2. Architecture

The current implementation consists of an AWS serverless backend and a locally deployed Kubernetes frontend.

### AWS backend

- **Amazon API Gateway (HTTP API):** Exposes the student registration endpoints.
- **AWS Lambda:** Executes the student registration and student listing operations.
- **Amazon DynamoDB:** Persists student registration records.
- **AWS IAM:** Provides execution permissions and service access controls.
- **Amazon CloudWatch:** Stores Lambda application logs.

### Frontend and local Kubernetes environment

- **HTML, CSS, JavaScript:** Browser-based student registration interface.
- **Nginx:** Serves the frontend application.
- **Docker:** Packages the frontend into a hardened container image.
- **kind:** Provides the local Kubernetes cluster.
- **Kubernetes:** Manages frontend deployments, services, health checks, and container security settings.
- **Helm:** Packages and validates Kubernetes application configurations.

### Architecture flow

```text
                 Browser
                    |
                    v
          Kubernetes Frontend
             (Nginx / Docker)
                    |
                    | HTTPS
                    v
             Amazon API Gateway
                    |
             +------+------+
             |             |
             v             v
        Signup Lambda   List Lambda
             |             |
             +------+------+
                    |
                    v
              DynamoDB
```

The frontend is currently deployed locally on kind, while the backend services run in AWS.

## 3. Technology Stack

| Area | Technologies |
|---|---|
| Cloud | AWS |
| API | Amazon API Gateway HTTP API |
| Serverless compute | AWS Lambda, Python 3.12 |
| Database | Amazon DynamoDB |
| Infrastructure as Code | Terraform |
| Frontend | HTML, CSS, JavaScript |
| Web server | Nginx Unprivileged |
| Containers | Docker |
| Kubernetes | Kubernetes, kind |
| Package management | Helm |
| CI/CD | Jenkins, GitHub Actions |
| Testing | Pytest, Moto |
| Code quality | Ruff |
| Python security | Bandit |
| Container security | Trivy |
| Kubernetes validation | Kubeconform |
| Metrics | Prometheus |
| Dashboards | Grafana |
| Log aggregation | Loki |
| Log collection | Grafana Alloy |
| Alerting | Alertmanager, Slack |
| Version control | Git, GitHub |

## 4. AWS Infrastructure and Terraform

AWS infrastructure is defined and managed using Terraform.

Current infrastructure includes:

- DynamoDB table using on-demand billing (`PAY_PER_REQUEST`).
- Student signup Lambda function.
- Student listing Lambda function.
- IAM roles and policies for Lambda execution.
- CloudWatch log groups with seven-day retention.
- API Gateway HTTP API.
- API Gateway routes for student registration and listing.
- Lambda invocation permissions.
- API Gateway CORS configuration.

### API endpoints

| Method | Endpoint | Function |
|---|---|---|
| POST | `/students` | Register a student |
| GET | `/students` | Retrieve registered students |

The API is deployed in AWS region `us-east-1`.

### Terraform commands

Initialize Terraform:

```bash
terraform -chdir=terraform init
```

Validate configuration:

```bash
terraform -chdir=terraform validate
```

Review infrastructure changes:

```bash
terraform -chdir=terraform plan
```

Retrieve the deployed API endpoint:

```bash
terraform -chdir=terraform output -raw api_endpoint
```

**Important:** Review Terraform plans carefully before applying changes. Destructive operations should be explicitly reviewed and approved.

## 5. Frontend Containerization and Security

The frontend is packaged using a custom Dockerfile based on:

`nginxinc/nginx-unprivileged:alpine`

Container hardening includes:

- Non-root execution using UID 101.
- Alpine package security updates.
- Unprivileged Nginx operation on port 8080.
- Custom Nginx configuration.
- Health-check endpoint at `/health`.
- Security-related HTTP response headers.
- Access and error logs directed to standard output and standard error.

### Build-time API configuration

The API endpoint is separated from the frontend application code using `frontend/config.js`.

The Dockerfile accepts an `API_ENDPOINT` build argument, allowing the same frontend source to be built with different backend endpoints.

Example:

```bash
API_URL=$(terraform -chdir=terraform output -raw api_endpoint)

docker build \
  --build-arg API_ENDPOINT="$API_URL" \
  -t student-registration-frontend:dev-hardened-v3 \
  ./frontend
```

The endpoint is public application configuration, not a secret. Sensitive credentials must never be passed through Docker build arguments.

## 6. Kubernetes Deployment

The frontend is deployed to a local three-node kind cluster.

The primary frontend Deployment is:

`student-registration-frontend`

It uses:

- Two replicas.
- A Kubernetes ClusterIP Service.
- Container port 8080.
- Readiness and liveness probes.
- CPU and memory requests and limits.
- Non-root execution.
- RuntimeDefault seccomp profile.
- Disabled privilege escalation.
- Dropped Linux capabilities.

### Load the Docker image into kind

```bash
kind load docker-image \
  student-registration-frontend:dev-hardened-v3 \
  --name student-registration
```

### Update the Deployment

```bash
kubectl set image deployment/student-registration-frontend \
  frontend=student-registration-frontend:dev-hardened-v3
```

### Verify rollout

```bash
kubectl rollout status deployment/student-registration-frontend
```

### Access the frontend locally

```bash
kubectl port-forward svc/student-registration-frontend 8084:80
```

Open:

`http://localhost:8084`

The local frontend communicates with the deployed AWS API.

## 7. CI/CD and Automated Validation

The repository uses Jenkins and GitHub Actions for different automation responsibilities.

### Jenkins

The Jenkins pipeline supports Python application validation and quality checks, including:

- Automated Python tests using Pytest.
- Python linting and formatting with Ruff.
- Static security analysis using Bandit.

### GitHub Actions

Current workflows include:

**Frontend Docker Security Scan**

- Builds the frontend Docker image.
- Scans the image using Trivy.
- Fails the workflow when HIGH or CRITICAL vulnerabilities are detected.
- Uploads the scan report as a workflow artifact.

**Helm Chart Validation**

- Lints the frontend Helm chart.
- Renders development, staging, and production configurations.
- Validates rendered Kubernetes manifests using Kubeconform.

These workflows provide automated validation and security checks. They do not currently constitute a fully automated AWS deployment pipeline.

## 8. Monitoring and Observability

A local observability stack is deployed alongside the Kubernetes learning environment.

| Component | Responsibility |
|---|---|
| Prometheus | Metrics collection and alert evaluation |
| Grafana | Metrics and dashboard visualization |
| Loki | Log aggregation |
| Grafana Alloy | Kubernetes log collection and forwarding |
| Alertmanager | Alert routing and notification management |
| Slack | Alert notifications |

Prometheus and Alertmanager have been configured with Slack notifications, and Slack delivery has been tested.

Alloy collects Kubernetes pod logs and forwards them to Loki.

This stack provides hands-on experience with Kubernetes monitoring, log aggregation, alerting, and operational troubleshooting.

## 9. Application Validation

The following integration tests have been completed:

- Terraform-managed AWS infrastructure deployed successfully.
- API Gateway GET request successfully retrieves student records.
- API Gateway POST request successfully registers a student.
- Registered student records persist in DynamoDB.
- Frontend successfully retrieves existing student records.
- Browser-based student registration successfully writes records to AWS.
- Frontend container runs as a non-root user.
- Kubernetes frontend Deployment successfully rolls out with two available replicas.

## 10. Repository Structure

```text
student-registration-serverless-devops/
│
├── .github/
│   └── workflows/
│       ├── frontend-security-scan.yml
│       └── helm-validation.yml
│
├── frontend/
│   ├── Dockerfile
│   ├── config.js
│   ├── index.html
│   └── nginx.conf
│
├── helm/
│   └── student-registration-frontend/
│
├── k8s/
│   └── frontend/
│       └── deployment.yaml
│
├── terraform/
│   ├── main.tf
│   ├── variables.tf
│   ├── outputs.tf
│   ├── api_gateway.tf
│   ├── dynamodb.tf
│   ├── iam.tf
│   └── lambda.tf
│
├── src/
│   └── lambdas/
│       ├── signup_students.py
│       └── list_students.py
│
├── tests/
│
├── Jenkinsfile
└── README.md
```

Additional files may exist in the repository for monitoring configuration, scripts, and project documentation.

## 11. Current Limitations and Future Improvements

The project is an evolving DevOps portfolio implementation. The following areas remain candidates for further development:

- Implement API authentication and authorization.
- Introduce environment-specific deployment configuration and promotion.
- Automate AWS infrastructure and application deployment through CI/CD.
- Evaluate remote Terraform state management and state locking.
- Improve frontend and backend configuration separation.
- Expand application monitoring, dashboards, and alert coverage.
- Implement backup and recovery procedures.
- Add integration and end-to-end testing to automated pipelines.
- Evaluate AWS-native frontend hosting and delivery options.
- Improve production-readiness, operational reliability, and security controls.

**Security note:** The current API Gateway endpoints do not enforce user authentication. The deployment is intended for development and demonstration, not unrestricted production use.

## 12. Development Environment

The project has been developed using:

- Ubuntu 24.04 LTS under WSL2.
- Docker Desktop.
- kind Kubernetes cluster.
- Helm.
- Terraform.
- AWS CLI.
- Git and GitHub.
- Jenkins.

AWS infrastructure is deployed in `us-east-1`.

## 13. Project Principles

- Infrastructure as Code wherever practical.
- Least-privilege IAM permissions.
- Secure container defaults.
- Automated testing and validation.
- Observable and maintainable application infrastructure.
- Cost-conscious AWS resource management.
- Incremental implementation and verification.
- Clear separation between implemented capabilities and planned improvements.

---

## 14. Observability Documentation

The EKS observability implementation uses Grafana Alloy, Loki, and Grafana
for centralized Kubernetes log collection, aggregation, and visualization.

See the detailed implementation guide:

- [EKS Observability – Loki, Alloy, and Grafana](docs/eks-observability.md)

The guide covers architecture, Helm deployments, Alloy configuration,
Loki storage and retention, Grafana dashboards, LogQL queries,
validation, and operational commands.

---
**Project status:** AWS serverless backend deployed and integration-tested. Kubernetes frontend deployed locally and successfully integrated with the AWS backend. CI/CD, security automation, and observability capabilities are implemented incrementally.
