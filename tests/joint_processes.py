"""Run the Godot game as four independent processes on localhost per transport."""
from pathlib import Path
import argparse
import os
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]
cli = argparse.ArgumentParser()
cli.add_argument("godot")
cli.add_argument("modes", nargs="*", default=["lan", "direct", "relay"])
cli.add_argument("--bundle",type=Path,help="test the Windows portable relay directory")
party = cli.add_mutually_exclusive_group()
party.add_argument("--iberia", action="store_true", help="select the four Iberian operators")
party.add_argument("--kazimierz", action="store_true", help="exercise all five knights across the three transports")
args = cli.parse_args()


def exercise(mode, work):
    relay = None
    games = []
    code = work / (mode + ".code")
    try:
        if mode == "relay":
            launch = ([str(args.bundle/"runtime/python.exe"), "-u", str(args.bundle/"joint-relay.pyz")]
                      if args.bundle else [sys.executable, "-u", "tools/joint/relay.py"])
            relay = subprocess.Popen(
                launch + ["--bind", "127.0.0.1"],
                cwd=ROOT, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
            )
            line = relay.stdout.readline().decode(errors="replace")
            if "127.0.0.1" not in line:
                raise RuntimeError(line + relay.stdout.read(1024).decode())
        for i in range(4):
            home = work / str(i)
            home.mkdir(exist_ok=True)
            env = dict(os.environ, APPDATA=str(home), LOCALAPPDATA=str(home), XDG_DATA_HOME=str(home))
            proc = subprocess.Popen(
                [args.godot, "--headless", "--path", str(ROOT),  "--script",
                 "res://tests/joint_peer.gd", "--", "host" if i == 0 else "guest", mode, str(code),
                 *(["--iberia"] if args.iberia else ["--kazimierz"] if args.kazimierz else [])],
                cwd=ROOT, env=env, stdout=(work / f"{mode}_{i}.out").open("wb"), stderr=subprocess.STDOUT,
            )
            games.append(proc)
            print("running",mode,proc.pid,flush=True)
        ok = len(games) == 4
        for i, proc in enumerate(games):
            proc.wait(timeout=90)
            out = (work / f"{mode}_{i}.out").read_text(encoding="utf-8",errors="replace")
            print(out[:1500], flush=True)
            ok &= not proc.returncode and "PASS" in out and "ERROR" not in out and "FAIL" not in out
        if not ok:
            raise RuntimeError("co-op integration failed: " + mode)
    finally:
        for proc in [*games, relay]:
            if proc and proc.poll() is None:
                proc.kill()
                proc.wait()


with tempfile.TemporaryDirectory(dir=os.environ.get("JOINT_TEST_DIR")) as folder:
    for mode in args.modes:
        exercise(mode, Path(folder))
