FROM ubuntu:24.04@sha256:541f4bc68ba6724c7bbf055e3f8e9fd1be134f690a5521a22e7904249ed82f09 AS fetch

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

RUN apt-get update && \
    DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        ca-certificates curl gnupg unzip && \
    rm -rf /var/lib/apt/lists/*

COPY --chmod=755 build/fetch.sh /usr/local/bin/fetch
COPY build/arch.sh /usr/local/lib/arch.sh
COPY build/aws-cli.asc /tmp/aws-cli.asc

ARG TARGETARCH
WORKDIR /tmp/fetch
RUN mkdir /out

# Every download is checked against the checksums its project publishes for that release,
# or against a hash pinned here when the project publishes none.

ARG KUBECTL_VERSION=1.38.0
ARG KUBELOGIN_VERSION=0.2.23
ARG HELM_VERSION=4.3.3
ARG KUSTOMIZE_VERSION=5.8.3
RUN . /usr/local/lib/arch.sh && \
    base=https://dl.k8s.io/release/v${KUBECTL_VERSION}/bin/linux/${ARCH} && \
    fetch "$base/kubectl" "$base/kubectl.sha256" && \
    install -m 755 kubectl /out/ && \
    base=https://github.com/Azure/kubelogin/releases/download/v${KUBELOGIN_VERSION} && \
    fetch "$base/kubelogin-linux-${ARCH}.zip" "$base/kubelogin-linux-${ARCH}.zip.sha256" && \
    unzip -q "kubelogin-linux-${ARCH}.zip" && \
    install -m 755 "bin/linux_${ARCH}/kubelogin" /out/ && \
    fetch "https://get.helm.sh/helm-v${HELM_VERSION}-linux-${ARCH}.tar.gz" \
          "https://get.helm.sh/helm-v${HELM_VERSION}-linux-${ARCH}.tar.gz.sha256sum" && \
    tar -xzf "helm-v${HELM_VERSION}-linux-${ARCH}.tar.gz" && \
    install -m 755 "linux-${ARCH}/helm" /out/ && \
    base=https://github.com/kubernetes-sigs/kustomize/releases/download/kustomize%2Fv${KUSTOMIZE_VERSION} && \
    fetch "$base/kustomize_v${KUSTOMIZE_VERSION}_linux_${ARCH}.tar.gz" "$base/checksums.txt" && \
    tar -xzf "kustomize_v${KUSTOMIZE_VERSION}_linux_${ARCH}.tar.gz" && \
    install -m 755 kustomize /out/ && \
    rm -rf /tmp/fetch/*

ARG K9S_VERSION=0.60.0
ARG KUBECTX_VERSION=0.11.0
ARG STERN_VERSION=1.35.0
ARG ARGOCD_VERSION=3.6.7
RUN . /usr/local/lib/arch.sh && \
    base=https://github.com/derailed/k9s/releases/download/v${K9S_VERSION} && \
    fetch "$base/k9s_Linux_${ARCH}.tar.gz" "$base/checksums.sha256" && \
    tar -xzf "k9s_Linux_${ARCH}.tar.gz" k9s && \
    install -m 755 k9s /out/ && \
    base=https://github.com/ahmetb/kubectx/releases/download/v${KUBECTX_VERSION} && \
    for tool in kubectx kubens; do \
        fetch "$base/${tool}_v${KUBECTX_VERSION}_linux_${ARCH_X}.tar.gz" "$base/checksums.txt" && \
        tar -xzf "${tool}_v${KUBECTX_VERSION}_linux_${ARCH_X}.tar.gz" "$tool" && \
        install -m 755 "$tool" /out/ ; \
    done && \
    base=https://github.com/stern/stern/releases/download/v${STERN_VERSION} && \
    fetch "$base/stern_${STERN_VERSION}_linux_${ARCH}.tar.gz" "$base/checksums.txt" && \
    tar -xzf "stern_${STERN_VERSION}_linux_${ARCH}.tar.gz" stern && \
    install -m 755 stern /out/ && \
    base=https://github.com/argoproj/argo-cd/releases/download/v${ARGOCD_VERSION} && \
    fetch "$base/argocd-linux-${ARCH}" "$base/cli_checksums.txt" && \
    install -m 755 "argocd-linux-${ARCH}" /out/argocd && \
    rm -rf /tmp/fetch/*

ARG TERRAFORM_VERSION=1.17.3
ARG TFLINT_VERSION=0.66.0
ARG TERRAFORM_DOCS_VERSION=0.25.1
RUN . /usr/local/lib/arch.sh && \
    base=https://releases.hashicorp.com/terraform/${TERRAFORM_VERSION} && \
    fetch "$base/terraform_${TERRAFORM_VERSION}_linux_${ARCH}.zip" "$base/terraform_${TERRAFORM_VERSION}_SHA256SUMS" && \
    unzip -q "terraform_${TERRAFORM_VERSION}_linux_${ARCH}.zip" terraform && \
    install -m 755 terraform /out/ && \
    base=https://github.com/terraform-linters/tflint/releases/download/v${TFLINT_VERSION} && \
    fetch "$base/tflint_linux_${ARCH}.zip" "$base/checksums.txt" && \
    unzip -q "tflint_linux_${ARCH}.zip" tflint && \
    install -m 755 tflint /out/ && \
    base=https://github.com/terraform-docs/terraform-docs/releases/download/v${TERRAFORM_DOCS_VERSION} && \
    fetch "$base/terraform-docs-v${TERRAFORM_DOCS_VERSION}-linux-${ARCH}.tar.gz" "$base/terraform-docs-v${TERRAFORM_DOCS_VERSION}.sha256sum" && \
    tar -xzf "terraform-docs-v${TERRAFORM_DOCS_VERSION}-linux-${ARCH}.tar.gz" terraform-docs && \
    install -m 755 terraform-docs /out/ && \
    rm -rf /tmp/fetch/*

ARG TRIVY_VERSION=0.77.0
ARG COSIGN_VERSION=3.1.7
ARG YQ_VERSION=4.55.1
RUN . /usr/local/lib/arch.sh && \
    base=https://github.com/aquasecurity/trivy/releases/download/v${TRIVY_VERSION} && \
    fetch "$base/trivy_${TRIVY_VERSION}_Linux-${ARCH_TRIVY}.tar.gz" "$base/trivy_${TRIVY_VERSION}_checksums.txt" && \
    tar -xzf "trivy_${TRIVY_VERSION}_Linux-${ARCH_TRIVY}.tar.gz" trivy && \
    install -m 755 trivy /out/ && \
    base=https://github.com/sigstore/cosign/releases/download/v${COSIGN_VERSION} && \
    fetch "$base/cosign-linux-${ARCH}" "$base/cosign_checksums.txt" && \
    install -m 755 "cosign-linux-${ARCH}" /out/cosign && \
    base=https://github.com/mikefarah/yq/releases/download/v${YQ_VERSION} && \
    curl -fsSL --retry 3 -O "$base/yq_linux_${ARCH}" && \
    column=$(curl -fsSL --retry 3 "$base/checksums_hashes_order" | grep -n '^SHA-256$' | cut -d: -f1) && \
    expected=$(curl -fsSL --retry 3 "$base/checksums" | awk -v n="yq_linux_${ARCH}" -v c="$((column + 1))" '$1 == n { print $c }') && \
    echo "$expected  yq_linux_${ARCH}" | sha256sum -c - && \
    install -m 755 "yq_linux_${ARCH}" /out/yq && \
    rm -rf /tmp/fetch/*

# Bicep publishes no checksums, so the hashes of both binaries are pinned.
ARG BICEP_VERSION=0.50.24
ARG BICEP_SHA256_AMD64=34ed5bae619f0f3ed2a131ea8b297a4a7236ca848ff31118a36732b52885a01f
ARG BICEP_SHA256_ARM64=d14c0eca310fba0e57215b8b36c00f8e7bdd08cff82ed7ab30a749effc971f7d
RUN . /usr/local/lib/arch.sh && \
    curl -fsSL --retry 3 -o bicep "https://github.com/Azure/bicep/releases/download/v${BICEP_VERSION}/bicep-linux-${ARCH_BICEP}" && \
    if [ "$ARCH" = amd64 ]; then expected=$BICEP_SHA256_AMD64; else expected=$BICEP_SHA256_ARM64; fi && \
    echo "$expected  bicep" | sha256sum -c - && \
    install -m 755 bicep /out/ && \
    rm -rf /tmp/fetch/*

# The AWS CLI is checked against AWS's PGP signature, with the key from the AWS CLI user guide.
ARG AWS_CLI_VERSION=2.44.10
RUN . /usr/local/lib/arch.sh && \
    curl -fsSL --retry 3 -o awscli.zip "https://awscli.amazonaws.com/awscli-exe-linux-${ARCH_AWS}-${AWS_CLI_VERSION}.zip" && \
    curl -fsSL --retry 3 -o awscli.zip.sig "https://awscli.amazonaws.com/awscli-exe-linux-${ARCH_AWS}-${AWS_CLI_VERSION}.zip.sig" && \
    export GNUPGHOME=/tmp/gnupg && mkdir -m 700 "$GNUPGHOME" && \
    gpg --batch --quiet --import /tmp/aws-cli.asc && \
    gpg --batch --list-keys --with-colons | grep -q '^fpr:::::::::FB5DB77FD5C118B80511ADA8A6310ACC4672475C:' && \
    gpg --batch --verify awscli.zip.sig awscli.zip && \
    unzip -q awscli.zip && \
    ./aws/install --install-dir /opt/aws-cli --bin-dir /out && \
    rm -rf /tmp/fetch/* "$GNUPGHOME"

FROM ubuntu:24.04@sha256:541f4bc68ba6724c7bbf055e3f8e9fd1be134f690a5521a22e7904249ed82f09

LABEL org.opencontainers.image.title="cloud-tools" \
      org.opencontainers.image.description="Azure, AWS and Google Cloud CLIs with Terraform, Kubernetes and security tools for DevOps and SRE work, in a non-root image" \
      org.opencontainers.image.vendor="Think-Cube" \
      org.opencontainers.image.authors="contact@thinkcube.dev" \
      org.opencontainers.image.licenses="MIT"

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

ENV LANG=C.UTF-8 \
    AZURE_CORE_COLLECT_TELEMETRY=false \
    AZURE_BICEP_USE_BINARY_FROM_PATH=true \
    AZURE_BICEP_CHECK_VERSION=false \
    CLOUDSDK_CORE_DISABLE_USAGE_REPORTING=true \
    AWS_PAGER="" \
    CHECKPOINT_DISABLE=1

# The Azure and Google Cloud CLIs come from their vendors' apt repositories,
# whose signing keys are checked by fingerprint.
ARG AZURE_CLI_VERSION=2.94.1
ARG GCLOUD_VERSION=596.0.2
# The upgrade is what lets the weekly rebuild pick up security patches
# while the base image stays pinned by digest.
RUN apt-get update && \
    DEBIAN_FRONTEND=noninteractive apt-get upgrade -y && \
    DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        bash-completion ca-certificates curl dnsutils git gnupg iputils-ping jq less \
        netcat-openbsd openssh-client python3 unzip vim-tiny && \
    install -d -m 755 /etc/apt/keyrings && \
    curl -fsSL https://packages.microsoft.com/keys/microsoft.asc | gpg --dearmor -o /etc/apt/keyrings/microsoft.gpg && \
    gpg --show-keys --with-colons /etc/apt/keyrings/microsoft.gpg | grep -q '^fpr:::::::::BC528686B50D79E339D3721CEB3E94ADBE1229CF:' && \
    curl -fsSL https://packages.cloud.google.com/apt/doc/apt-key.gpg | gpg --dearmor -o /etc/apt/keyrings/cloud.google.gpg && \
    gpg --show-keys --with-colons /etc/apt/keyrings/cloud.google.gpg | grep -q '^fpr:::::::::35BAA0B33E9EB396F59CA838C0BA5CE6DC6315A3:' && \
    echo "deb [signed-by=/etc/apt/keyrings/microsoft.gpg] https://packages.microsoft.com/repos/azure-cli/ noble main" \
        > /etc/apt/sources.list.d/azure-cli.list && \
    echo "deb [signed-by=/etc/apt/keyrings/cloud.google.gpg] https://packages.cloud.google.com/apt cloud-sdk main" \
        > /etc/apt/sources.list.d/google-cloud-sdk.list && \
    apt-get update && \
    DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        "azure-cli=${AZURE_CLI_VERSION}-1~noble" \
        "google-cloud-cli=${GCLOUD_VERSION}-0" \
        "google-cloud-cli-gke-gcloud-auth-plugin=${GCLOUD_VERSION}-0" && \
    rm -rf /var/lib/apt/lists/*

COPY --from=fetch /opt/aws-cli /opt/aws-cli
COPY --from=fetch /out/ /usr/local/bin/

# Bash completion for the tools that generate it.
RUN for tool in kubectl helm kustomize argocd cosign; do \
        "$tool" completion bash > "/usr/share/bash-completion/completions/$tool"; \
    done && \
    stern --completion bash > /usr/share/bash-completion/completions/stern && \
    yq shell-completion bash > /usr/share/bash-completion/completions/yq && \
    echo 'complete -C /usr/local/bin/terraform terraform' > /usr/share/bash-completion/completions/terraform && \
    echo 'complete -C /usr/local/bin/aws_completer aws' > /usr/share/bash-completion/completions/aws

RUN groupadd -g 10001 app && \
    useradd -u 10001 -g app -m -d /home/app -s /bin/bash app && \
    install -d -o app -g app /work

WORKDIR /work

USER 10001:10001

CMD ["bash"]
