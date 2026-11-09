#!/usr/bin/env bash
# Pulls the images of lab 2. Run it once, at home, with a good connection (about 1.5 GB).
# Docker Desktop shares its image store with Kubernetes, so the cluster finds them.
set -e
docker pull prom/prometheus:v2.53.0
docker pull grafana/grafana:11.1.0
docker pull quay.io/argoproj/argocd:v2.13.3
docker pull redis:7.0.15-alpine
docker pull williamyeh/hey
docker pull curlimages/curl
echo "All images are here."
