import base64
import hmac
import json
import os
from pathlib import Path
import resource
import shutil
import signal
import subprocess
import sys
from http.server import BaseHTTPRequestHandler, HTTPServer
from threading import Thread

WORK = Path("/work")
REPO = WORK / "repo"
POSTGRES = Path("/tmp/postgres")
MAX_DIFF = 8 * 1024 * 1024
MAX_REQUEST = 4 * 1024 * 1024


def send(message):
    print(json.dumps(message), flush=True)


class CompletionHandler(BaseHTTPRequestHandler):
    def log_message(self, *_args):
        pass

    def do_POST(self):
        token = self.server.token
        if self.path != "/v1/chat/completions":
            self.send_error(404)
            return
        if not hmac.compare_digest(self.headers.get("Authorization", ""), "Bearer " + token):
            self.send_error(401)
            return

        try:
            length = int(self.headers.get("Content-Length", "0"))
            if not 0 < length <= MAX_REQUEST:
                self.send_error(413)
                return
            body = json.loads(self.rfile.read(length))
            send({"type": "completion", "token": token, "body": body})
            response = json.loads(sys.stdin.buffer.readline(32 * 1024 * 1024))
        except (ValueError, OSError):
            self.send_error(502)
            return

        payload = response.get("body", '{"error":{"message":"Model request failed"}}').encode()
        self.send_response(response["status"])
        self.send_header("Content-Type", response.get("content_type") or "application/json")
        self.send_header("Content-Length", str(len(payload)))
        self.end_headers()
        self.wfile.write(payload)


def git(*args, **kwargs):
    return subprocess.run(["git", "-c", "core.hooksPath=/dev/null", *args],
                          cwd=REPO, check=True, stderr=subprocess.DEVNULL, **kwargs)


def checkout(config):
    REPO.mkdir()
    object_format = "sha256" if len(config["base"]) == 64 else "sha1"
    git("init", "--quiet", "--object-format=" + object_format)
    with (WORK / "snapshot.pack").open("w+b") as pack:
        remaining = config["pack_size"]
        while remaining:
            chunk = sys.stdin.buffer.read(min(remaining, 65536))
            if not chunk:
                raise EOFError("Incomplete Git snapshot")
            pack.write(chunk)
            remaining -= len(chunk)
        pack.seek(0)
        git("index-pack", "--stdin", stdin=pack, stdout=subprocess.DEVNULL)
    (WORK / "snapshot.pack").unlink()
    git("checkout", "--quiet", "--detach", config["base"])


def link_dependencies(runtime):
    for source, target in runtime.get("seeds", {}).items():
        shutil.copytree(source, target, symlinks=True, dirs_exist_ok=True)
    for name, source in runtime.get("links", {}).items():
        target = REPO / name
        if not target.exists() and not target.is_symlink():
            os.symlink(source, target)


def generated_paths(runtime):
    paths = list(runtime.get("links", {}))
    for target in runtime.get("seeds", {}).values():
        if Path(target).is_relative_to(REPO):
            paths.append(str(Path(target).relative_to(REPO)))
    return paths


def start_postgres(env, log):
    bin_dir = sorted(Path("/usr/lib/postgresql").glob("*/bin"))[-1]
    data = POSTGRES / "data"
    socket = POSTGRES / "socket"
    socket.mkdir(parents=True)
    commands = [
        [bin_dir / "initdb", "-D", data, "-U", "meelting", "-A", "trust", "--encoding=UTF8", "--locale=C.UTF-8"],
        [bin_dir / "pg_ctl", "-D", data, "-l", POSTGRES / "server.log", "-w",
         "-o", f"-k {socket} -c fsync=off", "start"],
    ]
    for command in commands:
        if subprocess.run(command, stdin=subprocess.DEVNULL, stdout=log, stderr=subprocess.STDOUT).returncode:
            return False
    env.update(PGHOST=str(socket), PGUSER="meelting")
    return True


def diff_from(base, excluded):
    git("add", "-A", "--", ".", *(f":(exclude){path}" for path in excluded), stdout=subprocess.DEVNULL)
    with (WORK / "proposal.diff").open("w+b") as diff:
        git("diff", "--cached", "--no-ext-diff", "--no-textconv", "--binary", base, "--",
            stdout=diff)
        diff.seek(0)
        content = diff.read(MAX_DIFF + 1)
        if len(content) > MAX_DIFF:
            raise ValueError("Proposed diff exceeds size limit")
        return base64.b64encode(content).decode()


def run_agent(config, port):
    model = config["model"]
    env = dict(os.environ, DEEPSEEK_API_KEY=config["token"],
               OPENCODE_CONFIG_CONTENT=json.dumps({
                   "model": "meelting/" + model,
                   "enabled_providers": ["meelting"],
                   "provider": {"meelting": {
                       "npm": "@ai-sdk/openai-compatible",
                       "name": "Meelting",
                       "options": {"baseURL": f"http://127.0.0.1:{port}/v1",
                                   "apiKey": config["token"]},
                       "models": {model: {"name": "DeepSeek Flash",
                                         "limit": {"context": 128000, "output": 8192}}},
                   }},
                   "permission": {"*": "allow", "external_directory": "deny",
                                  "webfetch": "deny", "websearch": "deny"},
               }))
    with (WORK / "agent.jsonl").open("w+b") as events:
        result = subprocess.run(
            ["opencode", "run", "--format", "json", "--",
             "Complete the repository task within its requested scope. Return a short summary of the outcome.\n\n" + config["prompt"]],
            cwd=REPO, env=env, stdin=subprocess.DEVNULL, stdout=events, stderr=subprocess.DEVNULL,
        )
        events.seek(0)
        summary = ""
        failed = result.returncode != 0
        for line in events:
            try:
                event = json.loads(line)
            except ValueError:
                continue
            if event.get("type") == "text":
                summary = (summary + "\n" + event["part"]["text"])[-32768:]
            if event.get("type") == "error":
                failed = True
        return not failed and bool(summary.strip()), summary.strip()


def run_test(config):
    env = dict(os.environ)
    runtime = config["runtime"]
    with (WORK / "tests.log").open("w+b") as log:
        if "postgres" in runtime.get("services", []) and not start_postgres(env, log):
            log.write(b"PostgreSQL could not start.\n")
            return 1, read_tail(log)
        steps = [*runtime.get("setup", []), config["test_command"]]
        for command in steps:
            test = subprocess.run(["/bin/sh", "-c", command], cwd=REPO, env=env,
                                  stdin=subprocess.DEVNULL, stdout=log, stderr=subprocess.STDOUT)
            if test.returncode:
                break
        return test.returncode, read_tail(log)


def read_tail(log):
    log.seek(max(0, log.tell() - 131072))
    return log.read().decode(errors="replace")


def main():
    signal.alarm(900)
    config = json.loads(sys.stdin.buffer.readline(1024 * 1024))
    resource.setrlimit(resource.RLIMIT_FSIZE, (512 * 1024 * 1024, 512 * 1024 * 1024))
    Path(os.environ["HOME"]).mkdir()
    checkout(config)
    link_dependencies(config["runtime"])
    server = HTTPServer(("127.0.0.1", 0), CompletionHandler)
    server.token = config["token"]
    Thread(target=server.serve_forever, daemon=True).start()
    agent_ok, summary = run_agent(config, server.server_port)
    diff = diff_from(config["base"], generated_paths(config["runtime"]))
    test_exit, output = run_test(config) if agent_ok else (None, "")
    send({"type": "result", "agent_ok": agent_ok, "summary": summary,
          "diff": diff, "test_exit_code": test_exit, "test_output": output})


if __name__ == "__main__":
    main()
