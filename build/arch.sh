# Architecture names used by the different release assets, from Docker's TARGETARCH.
case "${TARGETARCH:?}" in
  amd64) ARCH=amd64 ARCH_X=x86_64 ARCH_AWS=x86_64 ARCH_TRIVY=64bit ARCH_BICEP=x64 ;;
  arm64) ARCH=arm64 ARCH_X=arm64 ARCH_AWS=aarch64 ARCH_TRIVY=ARM64 ARCH_BICEP=arm64 ;;
  *) echo "unsupported architecture: $TARGETARCH" >&2; exit 1 ;;
esac
