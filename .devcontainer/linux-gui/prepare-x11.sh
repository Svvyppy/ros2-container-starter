#!/usr/bin/env bash
set -euo pipefail

if [[ -z "${DISPLAY:-}" ]]; then
  echo 'The Linux GUI profile requires DISPLAY. Open VS Code from a local X11 or XWayland session.' >&2
  exit 1
fi

if ! command -v xauth >/dev/null; then
  echo 'Install xauth on the Linux host and reopen the dev container.' >&2
  exit 1
fi

umask 077
auth_dir="$HOME/.cache/ros2-container-starter/x11"
mkdir -p "$auth_dir"
auth_file=$(mktemp "$auth_dir/Xauthority.XXXXXX")
trap 'rm -f -- "$auth_file"' EXIT

# Accept the same display cookie from the container's hostname.
xauth nlist "$DISPLAY" | sed 's/^..../ffff/' | xauth -f "$auth_file" nmerge -
if [[ ! -s "$auth_file" ]]; then
  printf 'No X11 cookie found for DISPLAY=%s. Check the host XAUTHORITY setting.\n' "$DISPLAY" >&2
  exit 1
fi

mv -f -- "$auth_file" "$auth_dir/Xauthority"
