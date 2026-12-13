#!/usr/bin/env bash
set -Eeuo pipefail

# Student Registration frontend deployment to Amazon EKS.
# Uses existing AWS infrastructure and the existing Helm release.
# Does not provision or modify AWS infrastructure.

CLUSTER="student-registration-eks"
AWS_PROFILE="terraform-user"
AWS_REGION="us-east-1"
NAMESPACE="default"
RELEASE="frontend-runtime-config"
DEPLOYMENT="frontend-runtime-config"
SERVICE="frontend-runtime-config"
CHART="helm/student-registration-frontend"
IMAGE_REPOSITORY="ghcr.io/roger4mbah/student-registration-frontend"

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

log() {
  echo
  echo "==> $1"
}

fail() {
  echo "ERROR: $1" >&2
  exit 1
}

for tool in aws kubectl helm git docker curl; do
  command -v "$tool" >/dev/null 2>&1 ||
    fail "Required tool not found: $tool"
done

log "Checking Git branch and working tree"

[[ "$(git branch --show-current)" == "main" ]] ||
  fail "Deployments must run from main"

[[ -z "$(git status --porcelain)" ]] ||
  fail "Working tree is not clean. Commit changes first."

TAG="$(git rev-parse HEAD)"
IMAGE="${IMAGE_REPOSITORY}:${TAG}"

log "Checking AWS identity"

IDENTITY="$(aws sts get-caller-identity \
  --profile "$AWS_PROFILE" \
  --query Arn \
  --output text)"

echo "AWS identity: $IDENTITY"

[[ "$IDENTITY" == "arn:aws:iam::118592773206:user/terraform_user" ]] ||
  fail "Unexpected AWS identity"

log "Checking EKS cluster"

CLUSTER_STATUS="$(aws eks describe-cluster \
  --name "$CLUSTER" \
  --region "$AWS_REGION" \
  --profile "$AWS_PROFILE" \
  --query 'cluster.status' \
  --output text)"

[[ "$CLUSTER_STATUS" == "ACTIVE" ]] ||
  fail "EKS cluster is not ACTIVE"

log "Checking Kubernetes context"

EXPECTED_CONTEXT="arn:aws:eks:${AWS_REGION}:118592773206:cluster/${CLUSTER}"
CURRENT_CONTEXT="$(kubectl config current-context)"

[[ "$CURRENT_CONTEXT" == "$EXPECTED_CONTEXT" ]] ||
  fail "Expected $EXPECTED_CONTEXT, found $CURRENT_CONTEXT"

kubectl get nodes >/dev/null ||
  fail "Unable to access EKS nodes"

log "Checking ALB Ingress"

ALB_HOST="$(kubectl get ingress student-registration-frontend \
  --namespace "$NAMESPACE" \
  -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')"

[[ -n "$ALB_HOST" ]] ||
  fail "Could not discover the ALB hostname"

echo "ALB hostname: $ALB_HOST"

log "Checking existing frontend resources"

kubectl get deployment "$DEPLOYMENT" -n "$NAMESPACE" >/dev/null ||
  fail "Frontend deployment not found"

kubectl get service "$SERVICE" -n "$NAMESPACE" >/dev/null ||
  fail "Frontend service not found"

log "Checking GHCR image"

echo "Image: $IMAGE"

docker manifest inspect "$IMAGE" >/dev/null ||
  fail "Image not available in GHCR: $IMAGE"

log "Pulling image"

docker pull "$IMAGE"

log "Validating Helm chart"


helm lint "$CHART" \
  --set-string apiEndpoint=https://gi2lsrr3n9.execute-api.us-east-1.amazonaws.com

log "Deploying frontend"

helm upgrade "$RELEASE" "$CHART" \
  --namespace "$NAMESPACE" \
  --reuse-values \
  --set image.repository="$IMAGE_REPOSITORY" \
  --set image.tag="$TAG" \
  --set image.pullPolicy=IfNotPresent \
  --wait \
  --atomic \
  --timeout 5m

log "Waiting for frontend rollout"

kubectl rollout status "deployment/$DEPLOYMENT" \
  --namespace "$NAMESPACE" \
  --timeout=180s

kubectl wait \
  --for=condition=Ready pod \
  -l "app.kubernetes.io/instance=$RELEASE" \
  --namespace "$NAMESPACE" \
  --timeout=180s

log "Verifying deployed image"

DEPLOYED_IMAGE="$(
  kubectl get deployment "$DEPLOYMENT" \
    --namespace "$NAMESPACE" \
    -o jsonpath='{.spec.template.spec.containers[0].image}'
)"

echo "Expected: $IMAGE"
echo "Deployed: $DEPLOYED_IMAGE"

[[ "$DEPLOYED_IMAGE" == "$IMAGE" ]] ||
  fail "Deployed image does not match expected image"

log "Checking frontend pods"

kubectl get pods \
  --namespace "$NAMESPACE" \
  -l "app.kubernetes.io/instance=$RELEASE" \
  -o wide

[[ -n "$ALB_HOST" ]] || fail "Could not discover the ALB hostname"

echo "ALB hostname: $ALB_HOST"

log "Checking ALB HTTP health"

curl --fail --silent --show-error \
  --max-time 20 \
  --output /dev/null \
  "http://${ALB_HOST}/health" ||
  fail "ALB health endpoint failed"

echo "ALB health check passed"

log "Deployment completed successfully"

