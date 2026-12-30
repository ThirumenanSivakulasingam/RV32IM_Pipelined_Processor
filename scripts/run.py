"""Assemble a program, run it on the CPU and make a waveform.

    python scripts/run.py programs/hazards/demo.s
    python scripts/run.py programs/hazards/demo.s --no-wave    (do not open GTKWave)

Results go to build/<program>/ : waves.vcd, pipeline.txt, program.lst, run.log
Lines such as  # expect x3 = 13  in the program are checked against the registers.
"""
import re
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "assembler"))
import assembler  # noqa: E402


def tool(name):
    """Find iverilog or vvp on the PATH or in the usual Windows folder."""
    found = shutil.which(name)
    if not found and Path(rf"C:\iverilog\bin\{name}.exe").exists():
        found = rf"C:\iverilog\bin\{name}.exe"
    if not found:
        sys.exit(f"error: {name} was not found. Install Icarus Verilog and add its bin folder to PATH.")
    return found


def open_gtkwave(folder):
    """Open the waveform with the ready-made signal list in scripts/cpu.gtkw."""
    usual = [r"C:\iverilog\gtkwave\bin\gtkwave.exe", r"C:\gtkwave\bin\gtkwave.exe",
             r"C:\Program Files\gtkwave\bin\gtkwave.exe", r"C:\gtkwave64\bin\gtkwave.exe"]
    program = shutil.which("gtkwave") or next((p for p in usual if Path(p).exists()), None)
    if not program:
        print("\nGTKWave was not found. Add its bin folder to PATH, or open the waveform by hand:")
        print(f"  gtkwave build/{folder.name}/waves.vcd scripts/cpu.gtkw")
        return
    subprocess.Popen([program, "waves.vcd", str(ROOT / "scripts" / "cpu.gtkw")], cwd=folder,
                     stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def simulate(top, extra, folder):
    """Compile all of rtl/ plus the extra files and run them inside folder."""
    sources = sorted((ROOT / "rtl").rglob("*.v")) + [ROOT / f for f in extra]
    built = subprocess.run([tool("iverilog"), "-g2012", "-s", top, "-o", str(folder / "sim.vvp"), *map(str, sources)],
                           capture_output=True, text=True)
    if built.returncode:
        return False, built.stderr or built.stdout
    ran = subprocess.run([tool("vvp"), "sim.vvp"], cwd=folder, capture_output=True, text=True)
    return ran.returncode == 0, ran.stdout + ran.stderr


def listing(source, words):
    """Address, machine word and source text, one line per instruction."""
    lines = []
    for raw in source.splitlines():
        text = re.split(r"#|//", raw)[0].rstrip()
        code = re.sub(r"^\s*(?:[A-Za-z_.$][\w.$]*\s*:\s*)*", "", text)
        if code and code.split()[0] not in (".text", ".globl", ".global"):
            lines.append(f"{len(lines) * 4:04x}  {words[len(lines)]:08x}  {text.strip()}")
    return "\n".join(lines) + "\n"


def run_program(path):
    """Returns (passed, report text)."""
    path = Path(path).resolve()
    source = path.read_text(encoding="utf-8")
    folder = ROOT / "build" / path.stem
    folder.mkdir(parents=True, exist_ok=True)
    try:
        words = assembler.assemble(source)
    except assembler.AsmError as error:
        return False, f"assembler error, {error}"
    (folder / "program.hex").write_text("".join(f"{w:08x}\n" for w in words))
    (folder / "program.lst").write_text(listing(source, words))

    ok, output = simulate("tb_cpu", ["testbench/integration/tb_cpu.v", "testbench/fixtures/retire_monitor.v"], folder)
    (folder / "run.log").write_text(output)
    regs = {int(n): v for n, v in re.findall(r"^REG x(\d+) ([0-9a-fxz]+)", output, re.M)}
    if not ok or not regs:
        return False, output
    stat = dict(re.findall(r"^STAT (\w+) (\d+)", output, re.M))

    report = []
    passed = "TIMEOUT" not in output
    if not passed:
        report.append("TIMEOUT: the program never reached  end: jal x0, end")
    expected = re.findall(r"#\s*expect\s+x(\d+)\s*=\s*(-?\w+)", source)
    for number, value in expected:
        want = f"{int(value, 0) & 0xFFFFFFFF:08x}"
        good = regs[int(number)] == want
        passed &= good
        report.append(f"  x{number:<3} = {regs[int(number)]}   {'ok' if good else 'WRONG, expected ' + want}")
    if not expected:
        report += [f"  x{n:<3} = {v}" for n, v in regs.items() if v != "00000000"]
    count, cycles = int(stat["instructions"]), int(stat["cycles"])
    report.append(f"  {count} instructions in {cycles} cycles, CPI = {cycles / max(count, 1):.2f} (caches start empty)")
    return passed, "\n".join(report)


if __name__ == "__main__":
    show_wave = "--no-wave" not in sys.argv
    sys.argv = [a for a in sys.argv if a != "--no-wave"]
    if len(sys.argv) != 2 or not Path(sys.argv[1]).is_file():
        sys.exit(__doc__)
    if Path(sys.argv[1]).suffix != ".s":
        sys.exit("error: choose a program file that ends in .s")
    good, text = run_program(sys.argv[1])
    name = Path(sys.argv[1]).stem
    print(f"{name}\n{text}\n{'PASS' if good else 'FAIL'}")
    if (ROOT / "build" / name / "waves.vcd").exists():
        print(f"\nWaveform: build/{name}/waves.vcd\nPipeline: build/{name}/pipeline.txt")
        if show_wave:
            open_gtkwave(ROOT / "build" / name)
    sys.exit(0 if good else 1)
