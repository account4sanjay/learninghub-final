# Shared setup for the LearningHub shell scripts (build.sh, start.sh, stop.sh, deploy.sh, test.sh).
# Sourced by them, not run directly.
#
# Works with either docker or podman, whichever is actually installed as a real executable. Must be
# a real file, not a shell alias (e.g. `alias docker=podman` in ~/.bashrc): bash only expands an
# alias for a literal word typed in a script, never for the result of a variable expansion — so an
# alias-only `docker` would pass a naive `docker version` check here, get stored in $ENGINE, and then
# fail every later `$ENGINE ...` / `$COMPOSE ...` call with "docker: command not found". If your box
# only has `docker` as an alias, add a tiny wrapper script instead, e.g.:
#   printf '#!/bin/sh\nexec podman "$@"\n' > ~/bin/docker && chmod +x ~/bin/docker   # ~/bin on PATH
if [ "$(type -t docker 2>/dev/null)" = file ]; then
  ENGINE=docker
elif [ "$(type -t podman 2>/dev/null)" = file ]; then
  ENGINE=podman
else
  echo "Neither 'docker' nor 'podman' is installed as a real executable on PATH (a shell alias isn't enough)." >&2
  exit 1
fi
COMPOSE="$ENGINE compose"

PROJECT="$(awk '/^name:/{print $2; exit}' docker-compose.yml)"

# host_port <service>: the host-side port of that service's first port mapping in docker-compose.yml
# (e.g. `host_port gateway-service` -> 8080); empty if it doesn't publish one.
host_port() {
  awk -v svc="  $1:" '
    $0 == svc { f=1; next }
    f && /^  [A-Za-z0-9_-]+:/ { exit }
    f && /- "[0-9]+:[0-9]+"/ { gsub(/[" -]/,""); split($0,p,":"); print p[1]; exit }
  ' docker-compose.yml
}

# compose_services: every service in docker-compose.yml that should run by default, i.e. not one
# gated behind `profiles:` (currently just gatling, the on-demand stress test). The real Docker
# Compose v2 CLI already excludes those from `config --services`, but podman-compose (used on some
# boxes, e.g. EC2) does not honor `profiles:` at all and lists every service regardless — which
# silently starts the stress-test container (actively generating load!) alongside everything else on
# every ./start.sh/./build.sh, starving the real services for CPU during an already-tight cold start.
# Filter it out ourselves so behavior is correct on both.
compose_services() {
  local profiled=($(awk '
    /^  [a-zA-Z0-9_-]+:$/ { if (name && profiled) print name; name=$1; sub(/:$/,"",name); profiled=0; next }
    /^    profiles:/ { profiled=1 }
    END { if (name && profiled) print name }
  ' docker-compose.yml))
  $COMPOSE config --services | while read -r s; do
    skip=false
    for p in "${profiled[@]+"${profiled[@]}"}"; do [ "$s" = "$p" ] && skip=true; done
    $skip || echo "$s"
  done
}
