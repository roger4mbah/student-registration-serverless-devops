#!/usr/bin/env bash
set -Eeuo pipefail

# Student Registration frontend deployment
# Deploys the GHCR image built for the current Git commit.

CLUSTER="student-registration"
NAMESPACE="default"
RELEASE="frontend-runtime-config"
DEPLOYMENT="frontend-runtime-config"
CHART="helm/student-registration-frontend"
IMAGE_REPOSITORY="ghcr.io/roger4mbah/student-registration-frontend"
LOCAL_PORT="8084"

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

log "Checking required tools"

for tool in docker kind kubectl helm git curl; do
  command -v "$tool" >/dev/null 2>&1 ||
    fail "Required tool not found: $tool"
done

log "Checking kind cluster"

kind get clusters | grep -Fxq "$CLUSTER" ||
  fail "kind cluster '$CLUSTER' does not exist"

log "Checking Git branch and working tree"

BRANCH="$(git branch --show-current)"
[[ "$BRANCH" == "main" ]] ||
  fail "Deployments must run from the main branch"

[[ -z "$(git status --porcelain)" ]] ||
  fail "Git working tree is not clean. Commit your changes first."

log "Checking Kubernetes context"

CURRENT_CONTEXT="$(kubectl config current-context)"
[[ "$CURRENT_CONTEXT" == "kind-$CLUSTER" ]] ||
  fail "Expected Kubernetes context kind-$CLUSTER, found $CURRENT_CONTEXT"

log "Checking existing frontend port-forward"

curl --fail --silent --show-error \
  --output /dev/null \
  "http://localhost:${LOCAL_PORT}/" ||
  fail "Frontend is not reachable on port $LOCAL_PORT. Start the existing port-forward first."

log "Identifying Git commit"

TAG="$(git rev-parse HEAD)"
IMAGE="${IMAGE_REPOSITORY}:${TAG}"

echo "Image: $IMAGE"

log "Pulling published image"

docker pull "$IMAGE"

log "Loading image into kind"

kind load docker-image "$IMAGE" --name "$CLUSTER"

log "Deploying with Helm"

helm upgrade "$RELEASE" "$CHART" \
  --namespace "$NAMESPACE" \
  --reuse-values \
  --set image.repository="$IMAGE_REPOSITORY" \
  --set image.tag="$TAG" \
  --set image.pullPolicy=IfNotPresent \
  --wait \
  --timeout 5m

log "Waiting for Kubernetes rollout"

kubectl rollout status "deployment/$DEPLOYMENT" \
  --namespace "$NAMESPACE" \
  --timeout=120s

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

log "Checking frontend replicas"

kubectl get pods \
  --namespace "$NAMESPACE" \
  -l "app.kubernetes.io/instance=$RELEASE"

log "Checking local frontend HTTP health"

curl --fail --silent --show-error \
  --output /dev/null \
  "http://localhost:${LOCAL_PORT}/" ||
  fail "Frontend health check failed on port $LOCAL_PORT"

echo "Frontend HTTP health check passed"

log "Checking banner asset"

curl --fail --silent --show-error \
  --output /dev/null \
  "http://localhost:${LOCAL_PORT}/assets/student-registration-banner.webp" ||
  fail "Frontend banner asset check failed"

echo "Banner asset check passed"

log "Deployment completed successfully"
