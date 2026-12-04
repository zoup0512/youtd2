"""Run both sides of the human campaign LAN regression with isolated saves."""

import argparse
import os
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory
from time import monotonic, sleep


SCENE = "res://src/tests/human_alliance_lan_probe.tscn"


def launch(engine, project, work, peer, outcome, party_size, output):
    profile = work / f"{peer}-{outcome}"
    profile.mkdir()
    env = dict(os.environ)
    for key in ("APPDATA", "LOCALAPPDATA", "XDG_DATA_HOME", "XDG_CONFIG_HOME", "XDG_CACHE_HOME"):
        env[key] = str(profile)
    return subprocess.Popen(
        [str(engine), "--headless", "--path", str(project), "--log-file",
         str(profile / "engine.log"), SCENE, "--",
         "host" if peer == "host" else "client", outcome, str(party_size)],
        env=env, stdout=output, stderr=subprocess.STDOUT,
        creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0),
    )


def read(path):
    return path.read_text(encoding="utf-8", errors="replace") if path.is_file() else ""


def run_room(engine, project, work, outcome, party_size):
    processes = []
    seats = ["host"] + [f"client-{n}" for n in range(1, party_size)]
    logs = {seat: work / f"{seat}-{outcome}" / "engine.log" for seat in seats}
    try:
        with (work / f"host-{outcome}.out").open("wb") as output:
            host = launch(engine, project, work, "host", outcome, party_size, output)
        processes.append(host)
        deadline = monotonic() + 100
        while "ALLIANCE_LAN_ROOM_READY" not in read(logs["host"]):
            if host.poll() is not None or monotonic() > deadline:
                raise RuntimeError("The host did not open a room")
            sleep(0.1)
        for seat in seats[1:]:
            with (work / f"{seat}-{outcome}.out").open("wb") as output:
                processes.append(launch(engine, project, work, seat, outcome, party_size, output))
        for process in processes:
            if process.wait(timeout=100) != 0:
                raise RuntimeError("A peer exited unsuccessfully")
        for seat, path in logs.items():
            role = "host" if seat == "host" else "client"
            expected = f"ALLIANCE_LAN_PASS {role} {outcome}"
            log = read(path)
            if expected not in log or "ERROR:" in log or "ALLIANCE_LAN_FAIL" in log:
                raise RuntimeError(f"Missing clean result from {role}")
            print(expected, f"({seat}, {party_size} players)")
    except Exception:
        for role, path in logs.items():
            if path.exists():
                lines = read(path).splitlines()
                first_errors = [line for line in lines if "ERROR:" in line][:6]
                print(f"--- {role} ---\n" + "\n".join(first_errors + lines[-15:]))
        raise
    finally:
        for process in processes:
            if process.poll() is None:
                process.terminate()
                process.wait(timeout=10)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("godot", type=Path)
    parser.add_argument("--project", type=Path, default=Path(__file__).resolve().parents[1])
    parser.add_argument("--players", type=int, choices=(2, 3, 4), default=2)
    args = parser.parse_args()
    # The Windows console companion launches the real engine as a child.
    # Use its sibling directly so timeouts can terminate the exact process.
    engine = args.godot
    if os.name == "nt" and engine.name.lower().endswith("_console.exe"):
        direct = engine.with_name(engine.name[:-len("_console.exe")] + ".exe")
        if direct.is_file():
            engine = direct
    with TemporaryDirectory(prefix="human-alliance-lan-") as directory:
        for result in ("win", "loss"):
            run_room(engine, args.project, Path(directory), result, args.players)
