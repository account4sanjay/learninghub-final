#!/usr/bin/env python3
"""
Tiny host-level runner for the admin "Gatling - Stress Test" UI page.

Exists only because stress-test.sh must run on the HOST (it invokes the host's docker/podman
compose), while every other backend service runs inside a container with no access to that. This
script is the bridge: gateway-service proxies /api/ops/** to it (see docker-compose.yml's
extra_hosts + gateway's application.yml route), and gateway's own SecurityConfig restricts that
whole prefix to the admin role before anything reaches here — this script trusts that and does no
auth of its own. It binds to 0.0.0.0 (containers reach the host via host.docker.internal, which is
NOT the loopback interface) so the real security boundary is: never open this port in the EC2
security group, and keep gateway's admin-only check in place.

Stdlib only, no pip install needed. Endpoints:
  POST /api/ops/stress-test/start   body: {"users":50,"rampSeconds":20,"durationSeconds":60}
  GET  /api/ops/stress-test/status  -> current/last run state
  GET  /api/ops/stress-test/report/<path>  -> static files from the last completed run's report
"""
import json
import mimetypes
import os
import subprocess
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import urlparse

ROOT = Path(__file__).resolve().parent
RESULTS_DIR = ROOT / "gatling" / "results"
PORT = int(os.environ.get("OPS_RUNNER_PORT", "7070"))

LIMITS = {"users": (1, 500), "rampSeconds": (1, 600), "durationSeconds": (1, 1800)}
DEFAULTS = {"users": 50, "rampSeconds": 20, "durationSeconds": 60}

state_lock = threading.Lock()
state = {"state": "idle", "startedAt": None, "finishedAt": None, "params": None, "runDir": None, "error": None}


def existing_run_dirs():
    if not RESULTS_DIR.is_dir():
        return set()
    return {p.name for p in RESULTS_DIR.iterdir() if p.is_dir()}


def run_stress_test(params):
    before = existing_run_dirs()
    env = dict(os.environ)
    env["USERS"] = str(params["users"])
    env["RAMP_SECONDS"] = str(params["rampSeconds"])
    env["DURATION_SECONDS"] = str(params["durationSeconds"])
    log_path = ROOT / "ops-runner-last.log"
    ok = False
    try:
        with open(log_path, "w") as log:
            proc = subprocess.run(
                ["./stress-test.sh"], cwd=ROOT, env=env, stdout=log, stderr=subprocess.STDOUT, timeout=3600,
            )
        ok = proc.returncode == 0
    except Exception as e:
        with state_lock:
            state["error"] = str(e)

    new_dirs = existing_run_dirs() - before
    run_dir = sorted(new_dirs)[-1] if new_dirs else None
    with state_lock:
        state["finishedAt"] = time.time()
        if run_dir:
            # A report dir exists even when Maven's own exit code is non-zero — that can just mean
            # one of Gatling's own pass/fail assertions (e.g. a 95th-percentile latency threshold)
            # wasn't met, not that the run failed to execute. Surface that distinction instead of
            # hiding a perfectly good, already-generated report behind a generic "failed" state.
            state["state"] = "done"
            state["runDir"] = run_dir
            state["assertionsFailed"] = not ok
        else:
            state["state"] = "failed"
            state["runDir"] = None
            if not state.get("error"):
                state["error"] = f"stress-test.sh exited non-zero — see {log_path}"


def validate_params(body):
    params = {}
    for key, (lo, hi) in LIMITS.items():
        v = body.get(key, DEFAULTS[key])
        try:
            v = int(v)
        except (TypeError, ValueError):
            raise ValueError(f"{key} must be an integer")
        if not (lo <= v <= hi):
            raise ValueError(f"{key} must be between {lo} and {hi}")
        params[key] = v
    return params


class Handler(BaseHTTPRequestHandler):
    def log_message(self, fmt, *args):
        pass  # keep stdout quiet; ops-runner.sh already redirects to a log file

    def _json(self, code, payload):
        body = json.dumps(payload).encode()
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_POST(self):
        path = urlparse(self.path).path
        if path != "/api/ops/stress-test/start":
            return self._json(404, {"error": "not found"})
        length = int(self.headers.get("Content-Length", 0))
        raw = self.rfile.read(length) if length else b"{}"
        try:
            body = json.loads(raw or b"{}")
            params = validate_params(body)
        except (json.JSONDecodeError, ValueError) as e:
            return self._json(400, {"error": str(e)})

        with state_lock:
            if state["state"] == "running":
                return self._json(409, {"error": "a stress test is already running"})
            state.update(state="running", startedAt=time.time(), finishedAt=None, params=params, runDir=None, error=None)

        threading.Thread(target=run_stress_test, args=(params,), daemon=True).start()
        self._json(202, {"state": "running", "params": params})

    def do_GET(self):
        path = urlparse(self.path).path
        if path == "/api/ops/stress-test/status":
            with state_lock:
                return self._json(200, dict(state))

        prefix = "/api/ops/stress-test/report/"
        if path.startswith(prefix) or path == prefix.rstrip("/"):
            with state_lock:
                run_dir = state.get("runDir")
            if not run_dir:
                return self._json(404, {"error": "no completed run yet"})
            rel = path[len(prefix):] or "index.html"
            # resolve-and-check: the served file must stay inside this run's report directory
            base = (RESULTS_DIR / run_dir).resolve()
            target = (base / rel).resolve()
            if base not in target.parents and target != base:
                return self._json(403, {"error": "forbidden"})
            if not target.is_file():
                return self._json(404, {"error": "not found"})
            ctype = mimetypes.guess_type(str(target))[0] or "application/octet-stream"
            data = target.read_bytes()
            self.send_response(200)
            self.send_header("Content-Type", ctype)
            self.send_header("Content-Length", str(len(data)))
            self.end_headers()
            self.wfile.write(data)
            return

        self._json(404, {"error": "not found"})


if __name__ == "__main__":
    server = ThreadingHTTPServer(("0.0.0.0", PORT), Handler)
    print(f"ops-runner listening on 0.0.0.0:{PORT} (serving {ROOT})")
    server.serve_forever()
