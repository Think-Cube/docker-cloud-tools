#!/usr/bin/env bash
set -euo pipefail

image=${1:?usage: smoke.sh <image>}

run() {
  docker run --rm -i --network none "$image" "$@"
}

# Capture output first, so grep -q never cuts a docker run short.
expect() {
  local pattern=$1 out
  shift
  out=$(run "$@" 2>&1)
  printf '%s: %s\n' "$1" "${out%%$'\n'*}"
  grep -qE "$pattern" <<< "$out"
}

test "$(run id -u < /dev/null)" != "0"

# Every tool starts, without network access, as the non-root user.
expect '^2\.' az version --output tsv --query '"azure-cli"'
expect '^Bicep CLI version' bicep --version
expect '^aws-cli/2\.' aws --version
expect '^Google Cloud SDK' gcloud version
expect '^Kubernetes v' gke-gcloud-auth-plugin --version
expect '^Terraform v1\.' terraform version
expect 'TFLint version' tflint --version
expect '^terraform-docs version' terraform-docs --version
expect '^Client Version: v1\.' kubectl version --client
expect '^kubelogin version' kubelogin --version
expect '^v[34]\.' helm version --short
expect '^v5\.' kustomize version
expect 'Version' k9s version --short
expect 'USAGE|Usage' kubectx --help
expect 'USAGE|Usage' kubens --help
expect '^version' stern --version
expect '^argocd: v3\.' argocd version --client --short
expect '^Version: 0\.' trivy --version
expect 'GitVersion' cosign version
expect 'version v4\.' yq --version
expect 'git version' git --version
expect '^jq-1\.' jq --version

# The Azure CLI uses the bundled Bicep binary instead of downloading its own.
expect '^Bicep CLI version' az bicep version

# Terraform and Helm work offline on local files.
expect 'has been successfully initialized|Success' bash -c \
  'cd /tmp && echo "output \"ok\" { value = true }" > main.tf && terraform init -input=false > /dev/null && terraform validate'
expect '1 chart\(s\) linted, 0 chart\(s\) failed' bash -c 'cd /tmp && helm create demo > /dev/null && helm lint demo'
expect '^b$' bash -c 'echo "a: b" | yq .a'

# Bash completion is installed for the main tools.
for tool in kubectl helm kustomize stern argocd cosign yq terraform aws; do
  run test -s "/usr/share/bash-completion/completions/$tool" < /dev/null
done
