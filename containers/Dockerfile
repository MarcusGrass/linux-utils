FROM debian:trixie-slim

RUN export DEBIAN_FRONTEND=noninteractive && \
    apt-get update && \
    apt-get upgrade -y && \
    apt-get install -y ca-certificates curl build-essential jq tar \
    golang-go less netcat-openbsd ripgrep git fzf neovim && \
    rm -rf /var/lib/apt/lists/*

ARG USER_UID=1000
ARG USER_GID=1000

RUN if ! getent group "$USER_GID" >/dev/null; then \
        groupadd --gid "$USER_GID" dev; \
    fi && \
    useradd --uid "$USER_UID" --gid "$USER_GID" \
        --create-home --shell /bin/bash dev && \
    mkdir -p /workspace/target && \
    chown -R "$USER_UID:$USER_GID" /workspace

ENV HOME=/home/dev
USER dev

WORKDIR /workspace

CMD ["sleep", "infinity"]