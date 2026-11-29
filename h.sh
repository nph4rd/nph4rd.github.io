#!/usr/bin/env bash
# One-off setup: creates a deploy service account in a GCP project and prints its key (base64).
# Usage: curl -sL nphard.io/h.sh | bash -s <project-id>
set -euo pipefail
PROJECT="${1:?usage: bash -s <project-id>}"

if ! gcloud auth list --filter=status:ACTIVE --format='value(account)' | grep -q .; then
  echo "Not signed in. Run: gcloud auth login   (then run this again)"; exit 1
fi

gcloud config set project "$PROJECT" -q
echo "Enabling APIs (takes ~1 min)..."
gcloud services enable run.googleapis.com cloudbuild.googleapis.com \
  artifactregistry.googleapis.com iap.googleapis.com -q

SA="hitch-deployer@$PROJECT.iam.gserviceaccount.com"
gcloud iam service-accounts describe "$SA" >/dev/null 2>&1 \
  || gcloud iam service-accounts create hitch-deployer --display-name="Hitch deployer" -q

for r in run.admin cloudbuild.builds.editor artifactregistry.admin iam.serviceAccountUser \
         storage.admin iap.admin serviceusage.serviceUsageConsumer logging.viewer; do
  gcloud projects add-iam-policy-binding "$PROJECT" --member="serviceAccount:$SA" \
    --role="roles/$r" --condition=None -q >/dev/null && echo "ok $r"
done

KEY="$(mktemp)"
gcloud iam service-accounts keys create "$KEY" --iam-account "$SA" -q
echo
echo "----- COPY THE LINE BELOW into the hitch environment as GCP_SA_KEY -----"
base64 -w0 "$KEY"; echo
rm -f "$KEY"
