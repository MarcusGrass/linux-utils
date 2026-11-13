#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 2 ]]; then
    echo "Usage: $0 /path/to/repository /path/to/container-home" >&2
    exit 1
fi

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
repo_dir="$(cd -- "$1" && pwd)"
mkdir -p -- "$2"
home_dir="$(cd -- "$2" && pwd)"

image="llm-prison-trixie"
container="llm-prison"
volume="llm-prison-volume"
user_id="$(id -u)"
group_id="$(id -g)"

if [[ "$user_id" -eq 0 ]]; then
    echo "Run this script as your regular user, not root." >&2
    exit 1
fi

docker build \
    --build-arg "USER_UID=$user_id" \
    --build-arg "USER_GID=$group_id" \
    --platform linux/arm64 \
    -t "$image" \
    "$script_dir"

docker volume create "$volume" >/dev/null
docker rm -f "$container" >/dev/null 2>&1 || true

# Initialize ownership of the persistent build volume only.
docker run --rm \
    --user 0:0 \
    --mount "type=volume,source=$volume,target=/target" \
    "$image" \
    chown -R "$user_id:$group_id" /target

docker run -d \
    -p 45566:45566 \
    --name "$container" \
    --read-only \
    --cap-drop=ALL \
    --security-opt=no-new-privileges:true \
    --tmpfs /tmp:rw,exec,nosuid,nodev,mode=1777 \
    --tmpfs /var/tmp:rw,exec,nosuid,nodev,mode=1777 \
    --mount "type=bind,source=$repo_dir,target=/workspace" \
    --mount "type=bind,source=$home_dir,target=/home/dev" \
    --mount "type=volume,source=$volume,target=/workspace/target" \
    "$image"

docker exec -it "$container" bash
