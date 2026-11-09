#!/usr/bin/env bash
# Installs a light Argo CD in the namespace argocd and opens the UI on http://localhost:31080
set -e
VERSION=v2.13.3
kubectl config use-context kind-calculator

kubectl create namespace argocd --dry-run=client -o yaml | kubectl apply -f -
# Server side apply: one of the CRDs is too big for a classic apply.
kubectl apply -n argocd --server-side --force-conflicts \
  -f "https://raw.githubusercontent.com/argoproj/argo-cd/$VERSION/manifests/install.yaml"

# We do not need single sign on, notifications or ApplicationSets. We save memory.
kubectl -n argocd delete deployment \
  argocd-dex-server argocd-notifications-controller argocd-applicationset-controller --ignore-not-found

# Plain HTTP for the UI. Git is checked every 30 seconds instead of every 3 minutes.
kubectl -n argocd patch configmap argocd-cmd-params-cm --type merge -p '{"data":{"server.insecure":"true"}}'
kubectl -n argocd patch configmap argocd-cm --type merge -p '{"data":{"timeout.reconciliation":"30s"}}'
kubectl -n argocd patch service argocd-server --type merge \
  -p '{"spec":{"type":"NodePort","ports":[{"name":"http","port":80,"targetPort":8080,"nodePort":31080}]}}'

# Restart so that the new settings are read.
kubectl -n argocd rollout restart deployment/argocd-server deployment/argocd-repo-server
kubectl -n argocd rollout restart statefulset/argocd-application-controller
kubectl -n argocd rollout status deployment/argocd-redis --timeout=300s
kubectl -n argocd rollout status deployment/argocd-repo-server --timeout=300s
kubectl -n argocd rollout status deployment/argocd-server --timeout=300s
kubectl -n argocd rollout status statefulset/argocd-application-controller --timeout=300s

echo
echo "Argo CD is ready."
echo "UI:       http://localhost:31080"
echo "User:     admin"
printf "Password: "
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d
echo
