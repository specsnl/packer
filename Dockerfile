# syntax=docker/dockerfile:1
# check=error=true

# Latest version: https://hub.docker.com/r/hashicorp/packer/tags?name=light
FROM hashicorp/packer:light-1.16.3 AS packer

# Latest version: https://github.com/specsnl/ansible/releases
FROM ghcr.io/specsnl/ansible:1.19.0

ENV PACKER_CONFIG_DIR=/root/.config/packer
ENV PACKER_PLUGIN_PATH=${PACKER_CONFIG_DIR}/plugins

# Latest version: https://github.com/UpCloudLtd/packer-plugin-upcloud/releases
ARG UPCLOUD_PLUGIN_VERSION=1.11.2
ARG UPCLOUD_PLUGIN_SHA256_AMD64=aecde6108073cc97c85646edc64c9ffa2323914f0e8d6c261f45f3e692e98010
ARG UPCLOUD_PLUGIN_SHA256_ARM64=bd1883b596d34641c96957d270ea0c8143e66d0ad5ccd7ee29eb0e3ce6b312ec

ARG TARGETARCH

COPY --from=packer /bin/packer /bin/packer

SHELL ["/bin/ash", "-eo", "pipefail", "-c"]

# The UpCloud plugin is installed from its release zip: `packer plugins install` would resolve the version
# through the unauthenticated GitHub API, which fails when the runner's shared rate limit is used up.
RUN case "${TARGETARCH}" in \
        amd64) UPCLOUD_PLUGIN_SHA256="${UPCLOUD_PLUGIN_SHA256_AMD64}" ;; \
        arm64) UPCLOUD_PLUGIN_SHA256="${UPCLOUD_PLUGIN_SHA256_ARM64}" ;; \
        *) echo "Unsupported architecture: ${TARGETARCH}" >&2; exit 1 ;; \
    esac \
    && packer plugins install github.com/hashicorp/docker \
    && packer plugins install github.com/hashicorp/ansible \
    && UPCLOUD_PLUGIN="packer-plugin-upcloud_v${UPCLOUD_PLUGIN_VERSION}_x5.0_linux_${TARGETARCH}" \
    && curl -fsSLo "/tmp/${UPCLOUD_PLUGIN}.zip" \
        "https://github.com/UpCloudLtd/packer-plugin-upcloud/releases/download/v${UPCLOUD_PLUGIN_VERSION}/${UPCLOUD_PLUGIN}.zip" \
    && echo "${UPCLOUD_PLUGIN_SHA256} */tmp/${UPCLOUD_PLUGIN}.zip" | sha256sum -c - \
    && unzip -q "/tmp/${UPCLOUD_PLUGIN}.zip" "${UPCLOUD_PLUGIN}" -d /tmp \
    && packer plugins install --path "/tmp/${UPCLOUD_PLUGIN}" github.com/UpCloudLtd/upcloud \
    && rm "/tmp/${UPCLOUD_PLUGIN}.zip" "/tmp/${UPCLOUD_PLUGIN}"

ENTRYPOINT ["/bin/packer"]
CMD ["version"]
