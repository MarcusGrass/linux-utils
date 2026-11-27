#!/usr/bin/env bash
set -euo pipefail

usage() {
    echo "Usage: doas $0 [--prison-network | --no-prison-network] <repo> <container-home> <container-name> <volume-name>"
    echo "  --prison-network     Create or reuse br-agent and apply prison firewall rules (default)."
    echo "  --no-prison-network  Use Docker's default bridge without prison firewall restrictions."
    echo "  Run via doas or sudo from a non-root account; repo, repo/target, and container-home must already exist."
    echo "  repo/target is only a mountpoint; build data is stored in the named Docker volume."
}

use_prison_network=true
while [[ $# -gt 0 ]]; do
    case "$1" in
        --prison-network) use_prison_network=true ;;
        --no-prison-network) use_prison_network=false ;;
        -h|--help) usage; exit 0 ;;
        --) shift; break ;;
        -*) echo "Unknown option: $1" >&2; usage >&2; exit 1 ;;
        *) break ;;
    esac
    shift
done

if [[ $# -ne 4 ]]; then
    usage >&2
    exit 1
fi

container="$3"
volume="$4"
if [[ ! "$container" =~ ^[a-zA-Z0-9][a-zA-Z0-9_.-]*$ ||
      ! "$volume" =~ ^[a-zA-Z0-9][a-zA-Z0-9_.-]*$ ]]; then
    echo "Container and volume names must start with a letter or digit and contain only letters, digits, _, . or -." >&2
    exit 1
fi

user_id="${SUDO_UID:-}"
group_id="${SUDO_GID:-}"
if [[ -n "${DOAS_USER:-}" ]]; then
    if ! user_id="$(id -u -- "$DOAS_USER")" ||
       ! group_id="$(id -g -- "$DOAS_USER")"; then
        echo "Cannot resolve the invoking doas user: $DOAS_USER" >&2
        exit 1
    fi
fi

if [[ "$EUID" -ne 0 || ! "$user_id" =~ ^[0-9]+$ ||
      ! "$group_id" =~ ^[0-9]+$ || "$user_id" -eq 0 ]]; then
    echo "Run this script with doas or sudo from your regular non-root account." >&2
    exit 1
fi

for directory in "$1" "$2" "$1/target"; do
    if [[ ! -d "$directory" ]]; then
        echo "Required directory does not exist: $directory. Create it as your regular user first." >&2
        exit 1
    fi
done

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
repo_dir="$(cd -- "$1" && pwd)"
home_dir="$(cd -- "$2" && pwd)"

git_mounts=(--mount "type=bind,source=$repo_dir/.git,target=/workspace/.git,readonly")
if [[ -f "$repo_dir/.git" ]]; then
    # Worktree gitfiles reference host paths; preserve them without exposing the host worktree.
    git_common_dir="$(git -c safe.directory="$repo_dir" -C "$repo_dir" \
        rev-parse --path-format=absolute --git-common-dir)"
    git_mounts+=(--mount "type=bind,source=$git_common_dir,target=$git_common_dir,readonly")
fi

image="llm-prison-trixie"
platform="$(docker version --format 'linux/{{.Server.Arch}}')"
bridge="br-agent"
subnet="172.30.50.0/24"

network="bridge"
if [[ "$use_prison_network" == true ]]; then
    network=""
    network_ids="$(docker network ls --filter driver=bridge --quiet)"
    while IFS= read -r candidate; do
        [[ -n "$candidate" ]] || continue
        candidate_bridge="$(docker network inspect \
            --format '{{index .Options "com.docker.network.bridge.name"}}' \
            "$candidate")"
        if [[ "$candidate_bridge" == "$bridge" ]]; then
            network="$candidate"
            break
        fi
    done <<< "$network_ids"

    if [[ -z "$network" ]]; then
        network="$(docker network create \
            --driver bridge \
            --opt "com.docker.network.bridge.name=$bridge" \
            --subnet "$subnet" \
            --ipv6=false \
            llm-prison-net)"
    fi

    network_config="$(docker network inspect \
        --format '{{.EnableIPv6}}:{{range .IPAM.Config}}{{.Subnet}};{{end}}' \
        "$network")"
    if [[ "$network_config" != "false:$subnet;" ]]; then
        echo "The $bridge network must use $subnet with IPv6 disabled." >&2
        exit 1
    fi

    iptables -w -S DOCKER-USER >/dev/null
    if ! iptables -w -C INPUT -i "$bridge" -j REJECT 2>/dev/null; then
        iptables -w -I INPUT 1 -i "$bridge" -j REJECT
    fi

    for range in \
        10.0.0.0/8 \
        172.16.0.0/12 \
        192.168.0.0/16 \
        169.254.0.0/16 \
        100.64.0.0/10
    do
        if ! iptables -w -C DOCKER-USER \
            -i "$bridge" -d "$range" -j REJECT 2>/dev/null
        then
            iptables -w -I DOCKER-USER 1 \
                -i "$bridge" -d "$range" -j REJECT
        fi
    done
fi

docker build \
    --pull \
    --platform "$platform" \
    --build-arg "USER_UID=$user_id" \
    --build-arg "USER_GID=$group_id" \
    -t "$image" \
    "$script_dir"

docker volume create "$volume" >/dev/null
docker rm -f "$container" >/dev/null 2>&1 || true

# Initialize ownership of the persistent build volume only.
docker run --rm \
    --platform "$platform" \
    --network none \
    --user 0:0 \
    --mount "type=volume,source=$volume,target=/target" \
    "$image" \
    chown -R "$user_id:$group_id" /target

docker run -d \
    --init \
    --platform "$platform" \
    -p 45566:45566 \
    --name "$container" \
    --network "$network" \
    --read-only \
    --cap-drop=ALL \
    --security-opt=no-new-privileges:true \
    --tmpfs /tmp:rw,exec,nosuid,nodev,mode=1777 \
    --tmpfs /var/tmp:rw,exec,nosuid,nodev,mode=1777 \
    --mount "type=bind,source=$repo_dir,target=/workspace" \
    "${git_mounts[@]}" \
    --mount "type=bind,source=$home_dir,target=/home/dev" \
    --mount "type=volume,source=$volume,target=/workspace/target" \
    "$image"

docker exec -it "$container" bash
