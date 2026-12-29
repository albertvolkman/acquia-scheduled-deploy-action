import argparse
import json
import math
import os
import statistics
import subprocess
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

TIMINGS = Path("artifacts/behat-timings.tsv")


def feature_files():
    paths = sorted(p for p in Path("features").glob("*.feature") if p.is_file())
    if not paths:
        raise ValueError("no features/*.feature files found")
    if any("\n" in str(p) or "\r" in str(p) for p in paths):
        raise ValueError("feature names must fit on one line in the timings file")
    return paths


def scenario_weight(path):
    count = 0
    in_examples = False
    header = False
    for line in path.read_text().splitlines():
        line = line.strip()
        if line.startswith(("Examples:", "Scenarios:")):
            in_examples = header = True
        elif in_examples and line.startswith("|"):
            if not header:
                count += 1
            header = False
        elif line and not line.startswith("#"):
            in_examples = False
            if line.startswith(("Scenario:", "Example:")):
                count += 1
    return max(1, count)


def plan(count):
    if not 1 <= count <= 256:
        raise ValueError("shard-count must be between 1 and 256")
    paths = feature_files()
    measured = {}
    if TIMINGS.is_file():
        for line in TIMINGS.read_text().splitlines():
            parts = line.split(maxsplit=1)
            if len(parts) != 2:
                continue
            try:
                seconds = float(parts[0])
            except ValueError:
                continue
            if math.isfinite(seconds) and seconds > 0:
                path = Path(parts[1])
                measured[path] = max(seconds, measured.get(path, 0))
    median = statistics.median_low(measured.values()) if measured else None
    weights = {p: measured.get(p, median) if measured else scenario_weight(p) for p in paths}
    shards = [[] for _ in range(min(count, len(paths)))]
    totals = [0.0] * len(shards)
    for path in sorted(paths, key=lambda p: (-weights[p], p)):
        index = min(range(len(shards)), key=totals.__getitem__)
        shards[index].append(str(path))
        totals[index] += weights[path]
    return {"include": [{"number": i, "files": files} for i, files in enumerate(shards, start=1)]}


def aggregate():
    titles = {}
    for path in feature_files():
        for line in path.read_text().splitlines():
            if line.strip().startswith("Feature:"):
                title = line.split(":", 1)[1].strip()
                # JUnit names cannot distinguish files with the same feature title.
                titles[title] = None if title in titles else path
                break

    durations = {}
    for report in Path("artifacts/junit-all").rglob("*.xml"):
        try:
            suites = ET.parse(report).iter("testsuite")
        except ET.ParseError:
            print(f"Skipping incomplete JUnit report: {report}", file=sys.stderr)
            continue
        for suite in suites:
            path = titles.get(suite.get("name"))
            try:
                seconds = float(suite.get("time", 0))
            except ValueError:
                continue
            if path and math.isfinite(seconds) and seconds > 0:
                durations[path] = max(seconds, durations.get(path, 0))
    TIMINGS.parent.mkdir(exist_ok=True)
    TIMINGS.write_text("".join(f"{durations[p]} {p}\n" for p in sorted(durations)))
    if durations:
        print("Slowest measured Behat features (seconds):")
        for path in sorted(durations, key=lambda p: (-durations[p], p))[:10]:
            print(f"{durations[path]:.2f}  {path}")
    return len(durations)


def run(files, profile, runner):
    if not isinstance(files, list) or not files:
        raise ValueError("a shard must contain at least one feature")
    available = {str(path) for path in feature_files()}
    if any(not isinstance(path, str) or path not in available for path in files):
        raise ValueError("shard contains an unknown feature path")
    if len(files) != len(set(files)):
        raise ValueError("duplicate feature in shard")
    common = [*runner, "--strict", "--verbose", "--config=.behat.artifact.yml",
              f"--profile={profile}", "--format=pretty"]
    first = ["--out=std", "--format=junit", "--out=artifacts/junit"]
    for attempt in range(3):
        options = first if attempt == 0 else ["--rerun"]
        result = subprocess.run([*common, *options, "--", *files])
        if result.returncode == 0:
            return 0
    return result.returncode


def output(name, value):
    with open(os.environ["GITHUB_OUTPUT"], "a") as stream:
        print(f"{name}={value}", file=stream)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("operation", choices=("plan", "timings", "run", "run-lando"))
    operation = parser.parse_args().operation
    if operation == "plan":
        matrix = plan(int(os.environ["SHARD_COUNT"]))
        output("matrix", json.dumps(matrix, separators=(",", ":")))
    elif operation == "timings":
        output("features", aggregate())
    else:
        runner = ["lando", "behat"] if operation == "run-lando" else ["scripts/ci-behat"]
        sys.exit(run(json.loads(os.environ["SHARD_FILES"]), os.environ["BEHAT_PROFILE"], runner))
