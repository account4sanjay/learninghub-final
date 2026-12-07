# Shared setup for the LearningHub shell scripts (build.sh, start.sh, stop.sh, redeploy.sh, test.sh).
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
