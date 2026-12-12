# syntax=docker/dockerfile:1
# check=error=true

# Latest version: https://hub.docker.com/r/hashicorp/packer/tags?name=light
FROM hashicorp/packer:light-1.16.3 AS packer

# Latest version: https://github.com/specsnl/ansible/releases
FROM ghcr.io/specsnl/ansible:1.19.0

ENV PACKER_CONFIG_DIR=/root/.config/packer
ENV PACKER_PLUGIN_PATH=${PACKER_CONFIG_DIR}/plugins

COPY --from=packer /bin/packer /bin/packer

# Packer resolves the UpCloud plugin through the GitHub API; the optional github_token build secret lifts its
# unauthenticated rate limit, which shared CI runners run into.
RUN --mount=type=secret,id=github_token,env=PACKER_GITHUB_API_TOKEN,required=false \
    packer plugins install github.com/hashicorp/docker \
    && packer plugins install github.com/hashicorp/ansible \
    && packer plugins install github.com/UpCloudLtd/upcloud

ENTRYPOINT ["/bin/packer"]
CMD ["version"]
