from pathlib import Path
import json
import subprocess
import sys

root = Path(__file__).resolve().parent
spec = json.loads((root / "check.json").read_text(encoding="utf-8"))
command = [sys.executable if item == "{python}" else item for item in spec["command"]]
result = subprocess.run([*command, "sample.json"], cwd=root, check=True, capture_output=True, text=True)
report = json.loads(result.stdout)
assert all(report[key] == value for key, value in spec["expected"].items()), report
invalid = subprocess.run([*command, "check.json"], cwd=root, capture_output=True, text=True)
assert invalid.returncode == 2 and invalid.stderr, "Malformed input was accepted"
print("Sample and invalid input checks passed.")

def check_edge_cases():
    from tempfile import TemporaryDirectory

    specification = json.loads((root / "check.json").read_text(encoding="utf-8"))
    with TemporaryDirectory() as folder:
        path = Path(folder) / "case.json"
        for case in specification["edge_cases"]:
            path.write_text(json.dumps(case["input"]), encoding="utf-8")
            result = subprocess.run([*specification["command"], str(path)], cwd=root,
                                    capture_output=True, text=True, encoding="utf-8", timeout=45)
            if "error" in case:
                assert result.returncode == 2 and case["error"] in result.stderr, result
            else:
                assert result.returncode == 0, result.stderr
                output = json.loads(result.stdout)
                assert all(output[key] == value for key, value in case["expected"].items()), output
    print("Edge cases passed.")

check_edge_cases()
