#!/usr/bin/env python3
"""Open the waveform and layouts used in the BCD adder defense."""

import argparse
from pathlib import Path
import shutil
import subprocess
import sys
from tempfile import TemporaryDirectory


ROOT = Path(__file__).resolve().parent
ROUTED_RUN = ROOT / "project_runs/run-ihbo2lb0"
SIZED_RUN = ROOT / "phase4/runs/run-ffr9mnz5/phase4/rc_work"


def first_available(*paths):
    return next((path for path in paths if path.is_file()), paths[0])


def print_log(label, path, markers=()):
    print(f"\n{label}: {path}")
    if not path.is_file():
        print("  Log file not found.")
        return
    for line in path.read_text(encoding="utf-8", errors="replace").splitlines():
        if not markers or any(marker in line for marker in markers):
            print(f"  {line.strip()}")


def show_logs(routed, sized):
    phase3 = routed.parent.parent
    phase4_results = sized.parent.parent / "results"
    print("\n=== Defense notes ===")
    print("Phase II verification logs:")
    print(f"  {ROOT / 'phase2/phase2_magic.log'}")
    print(f"  {ROOT / 'phase2/phase2_lvs.log'}")
    print("  Cell bounding-box dimensions: see Table 3.9 of the report.")
    print_log(
        "Phase III - die, core and placement",
        phase3 / "logs/pnr.log",
        ("[INFO IFP-0100]", "[INFO IFP-0101]", "[INFO IFP-0102]", "[INFO DPL-0009]"),
    )
    print(f"  Setup timing: {phase3 / 'reports/sta_setup.rpt'}")
    print(f"  Hold timing:  {phase3 / 'reports/sta_hold.rpt'}")
    print_log("Phase IV - measured results", first_available(
        phase4_results / "summary.txt", ROOT / "phase4/results/summary.txt",
    ))
    print(f"  Sizing calculation: {phase4_results / 'logical_effort.log'}")


def create_waveform(directory):
    sources = (
        "adder_4bit.sv", "correction_logic.sv", "decoder_7seg.sv",
        "top_bcd_adder.sv", "tb_top_bcd_adder.sv",
    )
    subprocess.run(
        ["iverilog", "-g2012", "-s", "tb_top_bcd_adder", "-o", "demo.vvp",
         *(str(ROOT / "phase1" / name) for name in sources)],
        cwd=directory, check=True,
    )
    subprocess.run(["vvp", "demo.vvp"], cwd=directory, check=True)
    return Path(directory) / "bcd_adder_waveform.vcd"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--logs-only", action="store_true", help="Print notes without opening viewers.")
    options = parser.parse_args()

    waveform = first_available(
        ROUTED_RUN / "phase1/bcd_adder_waveform.vcd",
        ROOT / "phase1/bcd_adder_waveform.vcd",
    )
    routed = first_available(
        ROUTED_RUN / "phase3/results/top_bcd_adder.gds",
        ROOT / "phase3/results/top_bcd_adder.gds",
    )
    sized = first_available(
        SIZED_RUN / "full_adder_sized_trial_v2.mag",
        ROOT / "phase4/rc_work/full_adder_sized_trial_v2.mag",
    )
    show_logs(routed, sized)
    if options.logs_only:
        return 0

    layouts = (
        ("Phase II - NAND2", "magic", ["-T", "scmos"], ROOT / "phase2/nand2_euler.mag"),
        ("Phase II - baseline full adder", "magic", ["-T", "scmos"], ROOT / "phase2/full_adder.mag"),
        ("Phase III - routed BCD adder", "klayout", [], routed),
        ("Phase IV - sized full adder", "magic", ["-T", "scmos"], sized),
    )

    tools = {"gtkwave", *(tool for _, tool, _, _ in layouts)}
    if not waveform.is_file():
        tools.update(("iverilog", "vvp"))
    missing_tools = sorted(tool for tool in tools if not shutil.which(tool))
    missing_files = [str(path) for _, _, _, path in layouts if not path.is_file()]
    if missing_tools or missing_files:
        for item in missing_tools + missing_files:
            print(f"Missing: {item}", file=sys.stderr)
        return 1

    try:
        with TemporaryDirectory(prefix="bcd-demo-") as directory:
            generated = not waveform.is_file()
            if generated:
                waveform = create_waveform(directory)
            waveform_viewer = subprocess.Popen(["gtkwave", str(waveform)])
            for label, tool, args, path in layouts:
                subprocess.Popen([tool, *args, path.name], cwd=path.parent)
                print(f"Opening {label}: {path.relative_to(ROOT)}", flush=True)
            if generated:
                waveform_viewer.wait()
    except (OSError, subprocess.CalledProcessError) as error:
        print(f"Could not launch demo: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
