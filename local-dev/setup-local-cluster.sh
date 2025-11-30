#!/bin/bash
set -euo pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
CLUSTER_NAME=${1:-local-dev}
CLUSTER_TYPE=${2:-k3d}
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
AUTO_INSTALL=${AUTO_INSTALL:-false}

echo -e "${GREEN}🚀 Creating $CLUSTER_TYPE cluster: $CLUSTER_NAME${NC}"

# Auto-install missing tools
install_tool() {
    local tool=$1
    local install_cmd=$2

    if ! command -v "$tool" &> /dev/null; then
        if [ "$AUTO_INSTALL" = "true" ]; then
            echo -e "${YELLOW}📦 Installing $tool...${NC}"
            eval "$install_cmd"
        else
            echo -e "${YELLOW}⚠️  $tool is not installed${NC}"
            read -p "Would you like to install $tool now? (y/n) " -n 1 -r
            echo
            if [[ $REPLY =~ ^[Yy]$ ]]; then
                eval "$install_cmd"
            else
                echo -e "${RED}❌ $tool is required. Install with: $install_cmd${NC}"
                exit 1
            fi
        fi
    fi
}

# Check and cleanup existing clusters
cleanup_existing() {
    echo -e "${BLUE}🔍 Checking for existing clusters...${NC}"

    case "$CLUSTER_TYPE" in
        kind)
            if kind get clusters 2>/dev/null | grep -q "^$CLUSTER_NAME$"; then
                echo -e "${YELLOW}⚠️  Found existing kind cluster: $CLUSTER_NAME${NC}"
                read -p "Delete existing cluster? (y/n) " -n 1 -r
                echo
                if [[ $REPLY =~ ^[Yy]$ ]]; then
                    kind delete cluster --name "$CLUSTER_NAME"
                else
                    echo -e "${RED}❌ Cannot proceed with existing cluster${NC}"
                    exit 1
                fi
            fi
            ;;
        k3d)
            if k3d cluster list 2>/dev/null | grep -q "$CLUSTER_NAME"; then
                echo -e "${YELLOW}⚠️  Found existing k3d cluster: $CLUSTER_NAME${NC}"
                read -p "Delete existing cluster? (y/n) " -n 1 -r
                echo
                if [[ $REPLY =~ ^[Yy]$ ]]; then
                    k3d cluster delete "$CLUSTER_NAME"
                else
                    echo -e "${RED}❌ Cannot proceed with existing cluster${NC}"
                    exit 1
                fi
            fi
            ;;
        minikube)
            if minikube profile list 2>/dev/null | grep -q "$CLUSTER_NAME"; then
                echo -e "${YELLOW}⚠️  Found existing minikube profile: $CLUSTER_NAME${NC}"
                read -p "Delete existing cluster? (y/n) " -n 1 -r
                echo
                if [[ $REPLY =~ ^[Yy]$ ]]; then
                    minikube delete --profile="$CLUSTER_NAME"
                else
                    echo -e "${RED}❌ Cannot proceed with existing cluster${NC}"
                    exit 1
                fi
            fi
            ;;
    esac
}

# Check prerequisites
check_prerequisites() {
    echo -e "${BLUE}🔍 Checking prerequisites...${NC}"

    # Check for Homebrew (macOS)
    if [[ "$OSTYPE" == "darwin"* ]]; then
        if ! command -v brew &> /dev/null; then
            echo -e "${RED}❌ Homebrew is not installed${NC}"
            echo "Install from: https://brew.sh"
            exit 1
        fi
    fi

    # Check/install kubectl
    install_tool "kubectl" "brew install kubectl"

    # Check/install Docker
    if ! command -v docker &> /dev/null; then
        echo -e "${RED}❌ Docker is not installed${NC}"
        echo "Install Docker Desktop from: https://www.docker.com/products/docker-desktop/"
        exit 1
    fi

    # Check if Docker is running
    if ! docker info &> /dev/null; then
        echo -e "${RED}❌ Docker is not running${NC}"
        echo "Please start Docker Desktop and try again"
        exit 1
    fi

    # Check/install cluster tool
    case "$CLUSTER_TYPE" in
        kind)
            install_tool "kind" "brew install kind"
            ;;
        k3d)
            install_tool "k3d" "brew install k3d"
            ;;
        minikube)
            install_tool "minikube" "brew install minikube"
            ;;
    esac

    echo -e "${GREEN}✅ Prerequisites met${NC}"
}

# Create cluster
create_cluster() {
    case "$CLUSTER_TYPE" in
        kind)
            echo -e "${BLUE}📦 Creating kind cluster...${NC}"
            if [ -f "$SCRIPT_DIR/kind-config.yaml" ]; then
                kind create cluster --name "$CLUSTER_NAME" --config "$SCRIPT_DIR/kind-config.yaml"
            else
                kind create cluster --name "$CLUSTER_NAME"
            fi
            ;;
        k3d)
            echo -e "${BLUE}📦 Creating k3d cluster...${NC}"
            if [ -f "$SCRIPT_DIR/k3d-config.yaml" ]; then
                k3d cluster create "$CLUSTER_NAME" --config "$SCRIPT_DIR/k3d-config.yaml"
            else
                k3d cluster create "$CLUSTER_NAME" \
                    --servers 1 \
                    --agents 2 \
                    --port "8080:80@loadbalancer" \
                    --port "8443:443@loadbalancer"
            fi
            ;;
        minikube)
            echo -e "${BLUE}📦 Creating minikube cluster...${NC}"
            minikube start \
                --profile="$CLUSTER_NAME" \
                --driver=docker \
                --cpus=4 \
                --memory=8192 \
                --disk-size=20g \
                --kubernetes-version=v1.28.0
            ;;
        *)
            echo -e "${RED}❌ Unknown cluster type: $CLUSTER_TYPE${NC}"
            echo "Usage: $0 <cluster-name> <kind|k3d|minikube>"
            exit 1
            ;;
    esac
}

# Install essential components
install_components() {
    echo -e "${YELLOW}📦 Installing essential components...${NC}"

    # Wait for cluster to be ready
    echo "Waiting for cluster to be ready..."
    kubectl wait --for=condition=ready nodes --all --timeout=300s

    # Install ingress-nginx
    echo "Installing ingress-nginx..."
    if [ "$CLUSTER_TYPE" == "kind" ]; then
        kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/main/deploy/static/provider/kind/deploy.yaml
    else
        kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/main/deploy/static/provider/cloud/deploy.yaml
    fi

    # Wait for ingress-nginx
    echo "Waiting for ingress-nginx to be ready..."
    kubectl wait --namespace ingress-nginx \
        --for=condition=ready pod \
        --selector=app.kubernetes.io/component=controller \
        --timeout=300s 2>/dev/null || true

    # Install metrics-server
    echo "Installing metrics-server..."
    kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml

    # Patch metrics-server for local development
    sleep 5
    kubectl patch deployment metrics-server -n kube-system \
        --type='json' \
        -p='[{"op": "add", "path": "/spec/template/spec/containers/0/args/-", "value": "--kubelet-insecure-tls"}]' 2>/dev/null || true

    echo -e "${GREEN}✅ Components installed${NC}"
}

# Print cluster info
print_info() {
    echo ""
    echo -e "${GREEN}🎉 Cluster created successfully!${NC}"
    echo ""
    echo -e "${BLUE}Cluster info:${NC}"
    kubectl cluster-info
    echo ""
    echo -e "${BLUE}Nodes:${NC}"
    kubectl get nodes
    echo ""
    echo -e "${YELLOW}📝 Next steps:${NC}"
    echo ""
    echo "  1. View all resources:"
    echo -e "     ${BLUE}kubectl get all -A${NC}"
    echo ""
    echo "  2. Install ArgoCD:"
    echo -e "     ${BLUE}make argocd-install${NC}"
    echo -e "     or: ${BLUE}kubectl apply -f $SCRIPT_DIR/../argocd/bootstrap/namespace.yaml${NC}"
    echo ""
    echo "  3. Deploy applications:"
    echo -e "     ${BLUE}kubectl create deployment demo --image=nginx${NC}"
    echo -e "     ${BLUE}kubectl expose deployment demo --port=80${NC}"
    echo ""
    echo "  4. Access via ingress (ports 8080/8443):"
    echo -e "     ${BLUE}kubectl create ingress demo --class=nginx --rule=\"demo.local/*=demo:80\"${NC}"
    echo ""
    echo "  5. To delete the cluster:"
    echo -e "     ${BLUE}make local-clean${NC}"
    echo -e "     or: ${BLUE}$SCRIPT_DIR/cleanup-local-cluster.sh $CLUSTER_NAME $CLUSTER_TYPE${NC}"
    echo ""
}

# Main execution
main() {
    cleanup_existing
    check_prerequisites
    create_cluster
    install_components
    print_info
}

main
