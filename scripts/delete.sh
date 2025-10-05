#!/bin/bash

# Complete cleanup script for Kubernetes Auto-Scaler project
# Author: Jonathan Reyes
# Description: Removes all deployed resources

set -e  # Exit on error

# Color codes for terminal output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}🗑️  Kubernetes Auto-Scaler Cleanup${NC}"
echo -e "${BLUE}========================================${NC}\n"

# Confirm deletion
echo -e "${YELLOW}⚠️  This script will delete all project resources.${NC}"
read -p "Are you sure? (y/N): " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo -e "${RED}❌ Operation cancelled${NC}"
    exit 1
fi

# Delete HPA (Horizontal Pod Autoscaler)
echo -e "\n${YELLOW}🗑️  Deleting HPA...${NC}"
kubectl delete -f ../manifests/hpa.yaml --ignore-not-found=true
echo -e "${GREEN}✅ HPA deleted${NC}"

# Delete services
echo -e "\n${YELLOW}🗑️  Deleting services...${NC}"
kubectl delete -f ../manifests/service.yaml --ignore-not-found=true
echo -e "${GREEN}✅ Services deleted${NC}"

# Delete deployment
echo -e "\n${YELLOW}🗑️  Deleting deployment...${NC}"
kubectl delete -f ../manifests/deployment.yaml --ignore-not-found=true
echo -e "${GREEN}✅ Deployment deleted${NC}"

# Uninstall Grafana
echo -e "\n${YELLOW}🗑️  Uninstalling Grafana...${NC}"
helm uninstall grafana -n monitoring --ignore-not-found 2>/dev/null || true
echo -e "${GREEN}✅ Grafana uninstalled${NC}"

# Uninstall Prometheus
echo -e "\n${YELLOW}🗑️  Uninstalling Prometheus...${NC}"
helm uninstall prometheus -n monitoring --ignore-not-found 2>/dev/null || true
echo -e "${GREEN}✅ Prometheus uninstalled${NC}"

# Wait for resources to terminate
echo -e "\n${YELLOW}⏳ Waiting for resources to terminate...${NC}"
sleep 5

# Delete monitoring namespace
echo -e "\n${YELLOW}🗑️  Deleting monitoring namespace...${NC}"
kubectl delete namespace monitoring --ignore-not-found=true --timeout=60s
echo -e "${GREEN}✅ Monitoring namespace deleted${NC}"

# Clean orphaned PVCs (Persistent Volume Claims)
echo -e "\n${YELLOW}🗑️  Cleaning PVCs...${NC}"
kubectl delete pvc --all --ignore-not-found=true 2>/dev/null || true
echo -e "${GREEN}✅ PVCs cleaned${NC}"

# Show final state
echo -e "\n${BLUE}========================================${NC}"
echo -e "${BLUE}📊 Final State${NC}"
echo -e "${BLUE}========================================${NC}\n"

echo -e "${YELLOW}Remaining pods:${NC}"
kubectl get pods --all-namespaces | grep -E "react-app|prometheus|grafana" || echo "None"

echo -e "\n${YELLOW}Remaining services:${NC}"
kubectl get services --all-namespaces | grep -E "react-app|prometheus|grafana" || echo "None"

echo -e "\n${YELLOW}Remaining HPAs:${NC}"
kubectl get hpa --all-namespaces || echo "None"

echo -e "\n${GREEN}✅ Cleanup completed!${NC}"
echo -e "${BLUE}Minikube is still running. To stop it: ${YELLOW}minikube stop${NC}"
echo -e "${BLUE}To completely delete the cluster: ${YELLOW}minikube delete${NC}\n"