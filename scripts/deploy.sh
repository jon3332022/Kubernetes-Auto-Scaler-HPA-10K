#!/bin/bash

# Complete deployment script for Kubernetes Auto-Scaler
# Author: Jonathan Reyes
# Description: Deploys React app with auto-scaling and monitoring

set -e  # Exit on error

# Color codes for terminal output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}🚀 Kubernetes Auto-Scaler Deployment${NC}"
echo -e "${BLUE}========================================${NC}\n"

# Verify Minikube is running
echo -e "${YELLOW}📋 Checking if Minikube is running...${NC}"
if ! minikube status > /dev/null 2>&1; then
    echo -e "${RED}❌ Minikube not running. Starting Minikube...${NC}"
    minikube start --driver=docker --memory=4096 --cpus=2
else
    echo -e "${GREEN}✅ Minikube is running${NC}"
fi

# Enable metrics-server (required for HPA)
echo -e "\n${YELLOW}📊 Enabling metrics-server in Minikube...${NC}"
minikube addons enable metrics-server
echo -e "${GREEN}✅ Metrics-server enabled${NC}"

# Add Helm repositories
echo -e "\n${YELLOW}📦 Adding Helm repositories...${NC}"
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo add grafana https://grafana.github.io/helm-charts
helm repo update
echo -e "${GREEN}✅ Helm repositories updated${NC}"

# Create monitoring namespace
echo -e "\n${YELLOW}🏗️  Creating monitoring namespace...${NC}"
kubectl create namespace monitoring --dry-run=client -o yaml | kubectl apply -f -
echo -e "${GREEN}✅ Namespace 'monitoring' created${NC}"

# Deploy Prometheus
echo -e "\n${YELLOW}📊 Deploying Prometheus...${NC}"
helm upgrade --install prometheus prometheus-community/prometheus \
  --namespace monitoring \
  -f ../monitoring/prometheus-values.yaml \
  --wait \
  --timeout 10m
echo -e "${GREEN}✅ Prometheus deployed successfully${NC}"

# Deploy Grafana
echo -e "\n${YELLOW}📈 Deploying Grafana...${NC}"
helm upgrade --install grafana grafana/grafana \
  --namespace monitoring \
  -f ../monitoring/grafana-values.yaml \
  --wait \
  --timeout 5m
echo -e "${GREEN}✅ Grafana deployed successfully${NC}"

# Wait for metrics-server to be ready
echo -e "\n${YELLOW}⏳ Waiting for metrics-server to be ready...${NC}"
kubectl wait --for=condition=ready pod -l k8s-app=metrics-server -n kube-system --timeout=120s
echo -e "${GREEN}✅ Metrics-server is ready${NC}"

# Deploy the application
echo -e "\n${YELLOW}🚀 Deploying React application...${NC}"
kubectl apply -f ../manifests/deployment.yaml
kubectl apply -f ../manifests/service.yaml
echo -e "${GREEN}✅ Application deployed${NC}"

# Wait for pods to be ready
echo -e "\n${YELLOW}⏳ Waiting for pods to be ready...${NC}"
kubectl wait --for=condition=ready pod -l app=react-app --timeout=120s
echo -e "${GREEN}✅ Pods are ready${NC}"

# Deploy HPA (Horizontal Pod Autoscaler)
echo -e "\n${YELLOW}⚡ Deploying Horizontal Pod Autoscaler...${NC}"
kubectl apply -f ../manifests/hpa.yaml
echo -e "${GREEN}✅ HPA deployed${NC}"

# Show deployment status
echo -e "\n${BLUE}========================================${NC}"
echo -e "${BLUE}📊 Deployment Status${NC}"
echo -e "${BLUE}========================================${NC}\n"

echo -e "${YELLOW}Pods:${NC}"
kubectl get pods -o wide

echo -e "\n${YELLOW}Services:${NC}"
kubectl get services

echo -e "\n${YELLOW}HPA Status:${NC}"
kubectl get hpa

echo -e "\n${YELLOW}Monitoring Pods:${NC}"
kubectl get pods -n monitoring

# Get access URLs
echo -e "\n${BLUE}========================================${NC}"
echo -e "${BLUE}🔗 Access URLs${NC}"
echo -e "${BLUE}========================================${NC}\n"

echo -e "${GREEN}To access your application, run:${NC}"
echo -e "${YELLOW}minikube service react-app-service${NC}\n"

echo -e "${GREEN}To access Grafana, run:${NC}"
echo -e "${YELLOW}kubectl port-forward -n monitoring svc/grafana 3000:80${NC}"
echo -e "Then open: ${BLUE}http://localhost:3000${NC}"
echo -e "User: ${YELLOW}admin${NC} | Password: ${YELLOW}admin123${NC}\n"

echo -e "${GREEN}To access Prometheus, run:${NC}"
echo -e "${YELLOW}kubectl port-forward -n monitoring svc/prometheus-server 9090:80${NC}"
echo -e "Then open: ${BLUE}http://localhost:9090${NC}\n"

echo -e "${GREEN}To monitor HPA in real-time:${NC}"
echo -e "${YELLOW}kubectl get hpa -w${NC}\n"

echo -e "${GREEN}✅ Deployment completed successfully!${NC}"