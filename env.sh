# Shared setup for the LearningHub shell scripts (build.sh, start.sh, stop.sh, redeploy.sh, test.sh).
# Sourced by them, not run directly.
#
# Works with either docker or podman, whichever is actually installed — and loads ~/.bash_aliases
# first, since some hosts define `docker` as a shell alias for `podman` rather than a real binary,
# and non-interactive scripts don't pick up aliases unless told to.
shopt -s expand_aliases
[ -f ~/.bash_aliases ] && source ~/.bash_aliases

if docker version >/dev/null 2>&1; then
  ENGINE=docker
elif podman version >/dev/null 2>&1; then
  ENGINE=podman
else
  echo "Neither 'docker' nor 'podman' is available (checked PATH and ~/.bash_aliases)." >&2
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
