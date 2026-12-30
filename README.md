# docker-cloud-tools

A toolbox image for DevOps and SRE work across Azure, AWS and Google Cloud: the three cloud CLIs, Terraform, the everyday Kubernetes tools, and image signing and scanning, all at pinned versions.

Use it as a shell on a workstation, as a container image in CI, or as the base of a dev container, so that everyone works with the same tool versions.

Images are built for `linux/amd64` and `linux/arm64`, run as a non-root user and ship with an SBOM, build provenance and a keyless signature.

## Images

Images are published to GitHub Container Registry as `ghcr.io/think-cube/cloud-tools`.

| Tag | Meaning | Changes? |
|---|---|---|
| `1.0.0` | Exact release | Never |
| `1.0`, `1`, `latest` | Newest matching release | With each release |
| `edge` | Newest build of `main` | With each merge and weekly rebuild |
| `edge-YYYYMMDD` | Weekly rebuild of `main` with current OS patches | Never |
| `sha-<commit>` | Build of one `main` commit | Never |

For production, pin by digest: `ghcr.io/think-cube/cloud-tools:1.0.0@sha256:...`.

The image is large, about 5 GB unpacked: the Azure and Google Cloud CLIs each bring their own Python runtime and libraries, and the Kubernetes and security tools are single large binaries. Pull it once and reuse it.

## What is in the image

| Area | Tools |
|---|---|
| Azure | `az` (Azure CLI), `bicep`, `kubelogin` for AKS clusters with Microsoft Entra ID |
| AWS | `aws` (AWS CLI v2) |
| Google Cloud | `gcloud` (Google Cloud CLI), `gke-gcloud-auth-plugin` |
| Infrastructure as code | `terraform`, `tflint`, `terraform-docs` |
| Kubernetes | `kubectl`, `helm`, `kustomize`, `k9s`, `kubectx`, `kubens`, `stern`, `argocd` |
| Security | `trivy`, `cosign` |
| Everyday | `git`, `jq`, `yq`, `curl`, `dig`, `ping`, `nc`, `ssh`, `vim`, bash completion |

Every tool's version is the `ARG` of the same name in the `Dockerfile`. Each download is checked against the checksums its project publishes for that release, the AWS CLI against AWS's PGP signature, and the Azure and Google Cloud CLIs come from their vendors' signed apt repositories.

## Usage

Start a shell with your current directory in `/work`:

```bash
docker run --rm -it -v "$PWD:/work" ghcr.io/think-cube/cloud-tools:1
```

Use your existing logins and kubeconfig by mounting them into the home of the image's user, `/home/app`:

```bash
docker run --rm -it \
  -v "$PWD:/work" \
  -v "$HOME/.azure:/home/app/.azure" \
  -v "$HOME/.aws:/home/app/.aws" \
  -v "$HOME/.config/gcloud:/home/app/.config/gcloud" \
  -v "$HOME/.kube:/home/app/.kube" \
  ghcr.io/think-cube/cloud-tools:1
```

Or sign in inside the container with `az login --use-device-code`, `aws sso login` or `gcloud auth login --no-launch-browser`.

The image runs as `app` (UID/GID `10001`). Mounted directories must be readable, and writable where the tools store tokens, by UID `10001`; on Linux you can instead run with your own IDs: `--user "$(id -u):$(id -g)"`.

Run a single command:

```bash
docker run --rm -v "$PWD:/work" ghcr.io/think-cube/cloud-tools:1 terraform fmt -check -recursive
```

### In CI

```yaml
jobs:
  plan:
    runs-on: ubuntu-latest
    container: ghcr.io/think-cube/cloud-tools:1
    steps:
      - uses: actions/checkout@v6
      - run: terraform init && terraform plan
```

### AI assistants

The image contains no AI assistants. The current releases of the Kubernetes assistants [K8sGPT](https://github.com/k8sgpt-ai/k8sgpt) and [kubectl-ai](https://github.com/GoogleCloudPlatform/kubectl-ai) bundle libraries with fixable critical vulnerabilities, and images with such vulnerabilities are not published; they will be added once releases with fixed dependencies are out. General-purpose coding assistants need their own account and licence.

To use one now, add it in your own image, accepting its vulnerabilities:

```dockerfile
FROM ghcr.io/think-cube/cloud-tools:1
USER root
# Install the assistant as its project describes, for example from a release binary or npm.
USER 10001:10001
```

These assistants send cluster data, such as resource names, events and logs, to an LLM provider; check that this is allowed for the cluster before using a hosted model.

## Verify an image

Check the signature:

```bash
cosign verify ghcr.io/think-cube/cloud-tools:1.0.0 \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com \
  --certificate-identity-regexp '^https://github\.com/Think-Cube/workflows/\.github/workflows/container-image\.yml@refs/tags/v.+$'
```

Read the SBOM and provenance:

```bash
docker buildx imagetools inspect ghcr.io/think-cube/cloud-tools:1.0.0 --format '{{ json .SBOM }}'
docker buildx imagetools inspect ghcr.io/think-cube/cloud-tools:1.0.0 --format '{{ json .Provenance }}'
```

## Build and test locally

```bash
docker build -t cloud-tools:local .
bash tests/smoke.sh cloud-tools:local
```

The smoke test runs every tool without network access as the non-root user, checks that the Azure CLI uses the bundled Bicep, and runs Terraform, Helm and yq on local files.

## Support

Only the newest release receives fixes. `main` is rebuilt every week, and images with fixable critical vulnerabilities are not published. Tool versions are checked weekly, and outdated ones are listed in a `version-check` issue. Report security issues through [GitHub private vulnerability reporting](https://github.com/Think-Cube/docker-cloud-tools/security/advisories/new).

## License

This project is licensed under the [MIT License](LICENSE). Each tool in the image keeps its own license; Terraform is licensed under the [Business Source License 1.1](https://github.com/hashicorp/terraform/blob/main/LICENSE).

## Contribution

Feel free to contribute by opening issues or pull requests. Your feedback and improvements are highly appreciated!
