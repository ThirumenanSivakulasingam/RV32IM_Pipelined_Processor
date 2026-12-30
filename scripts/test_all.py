"""Run every unit testbench, the memory fixture, the assembler test and every program.

    python scripts/test_all.py

The summary is also saved in evidence/logs/summary.txt
"""
import re
import shutil
import subprocess
import sys

from run import ROOT, run_program, simulate

lines, failed = [], 0


def note(name, passed, detail=""):
    global failed
    failed += not passed
    lines.append(f"{'PASS' if passed else 'FAIL'}  {name:<28} {detail}")
    print(lines[-1], flush=True)


benches = [(b.stem, [f"testbench/unit/{b.name}"]) for b in sorted((ROOT / "testbench/unit").glob("tb_*.v"))]
benches.append(("tb_memory_subsystem", ["testbench/fixtures/tb_memory_subsystem.v"]))
for top, files in benches:
    folder = ROOT / "build" / "unit" / top
    folder.mkdir(parents=True, exist_ok=True)
    shutil.copy(ROOT / "testbench/unit/instruction_memory.hex", folder / "program.hex")
    if top == "tb_retire_monitor":
        files = files + ["testbench/fixtures/retire_monitor.v"]
    ok, output = simulate(top, files, folder)
    (folder / "run.log").write_text(output)
    results = re.findall(r"^@?([A-Z]+-\d\d[a-d]?) (PASS|FAIL)", output, re.M)
    good = ok and bool(results) and all(r == "PASS" for _, r in results)
    note(top, good, " ".join(i if r == "PASS" else i + "(FAIL)" for i, r in results) or "no result, see build/unit/" + top + "/run.log")

test = subprocess.run([sys.executable, str(ROOT / "assembler/assembler.py"), "--selftest"], capture_output=True, text=True)
note("assembler", test.returncode == 0, "SYS-05")

for program in sorted((ROOT / "programs").rglob("*.s")):
    good, report = run_program(program)
    note(f"{program.parent.name}/{program.name}", good, report.strip().splitlines()[-1].strip())

lines.append(f"\n{len(lines) - failed} of {len(lines)} passed")
print(lines[-1])
(ROOT / "evidence/logs").mkdir(parents=True, exist_ok=True)
(ROOT / "evidence/logs/summary.txt").write_text("\n".join(lines) + "\n")
sys.exit(1 if failed else 0)
