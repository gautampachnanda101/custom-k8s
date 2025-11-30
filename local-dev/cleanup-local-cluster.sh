#!/bin/bash
set -euo pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Configuration
CLUSTER_NAME=${1:-local-dev}
CLUSTER_TYPE=${2:-kind}

echo -e "${YELLOW}🗑️  Deleting $CLUSTER_TYPE cluster: $CLUSTER_NAME${NC}"

# Confirmation (skip if SKIP_CONFIRM is set)
if [ "${SKIP_CONFIRM:-false}" != "true" ]; then
    read -p "Are you sure you want to delete the cluster '$CLUSTER_NAME'? (y/N) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        echo "Aborted."
        exit 0
    fi
fi

# Delete cluster
case "$CLUSTER_TYPE" in
    kind)
        if kind get clusters | grep -q "^$CLUSTER_NAME$"; then
            kind delete cluster --name "$CLUSTER_NAME"
        else
            echo -e "${RED}❌ kind cluster '$CLUSTER_NAME' not found${NC}"
            kind get clusters
            exit 1
        fi
        ;;
    k3d)
        if k3d cluster list | grep -q "$CLUSTER_NAME"; then
            k3d cluster delete "$CLUSTER_NAME"
        else
            echo -e "${RED}❌ k3d cluster '$CLUSTER_NAME' not found${NC}"
            k3d cluster list
            exit 1
        fi
        ;;
    minikube)
        if minikube profile list | grep -q "$CLUSTER_NAME"; then
            minikube delete --profile="$CLUSTER_NAME"
        else
            echo -e "${RED}❌ minikube profile '$CLUSTER_NAME' not found${NC}"
            minikube profile list
            exit 1
        fi
        ;;
    *)
        echo -e "${RED}❌ Unknown cluster type: $CLUSTER_TYPE${NC}"
        echo "Usage: $0 <cluster-name> <kind|k3d|minikube>"
        exit 1
        ;;
esac

echo -e "${GREEN}✅ Cluster '$CLUSTER_NAME' deleted successfully!${NC}"
