#!/usr/bin/env bash
# Puts the Calculator back to a clean state. Run it once at the start of lab 2.
# It removes what you changed by hand in lab 1 (autoscaler, limits, env variables).
# The pipeline deploys the five services again at your next push.
set -e
kubectl config use-context kind-calculator
kubectl -n calculator delete hpa --all --ignore-not-found
kubectl -n calculator delete deployment --all --ignore-not-found
kubectl -n calculator delete service --all --ignore-not-found
echo "Clean. Your next push deploys the Calculator again."
