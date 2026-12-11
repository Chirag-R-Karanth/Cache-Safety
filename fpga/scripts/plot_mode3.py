#!/usr/bin/env python3
"""Plot genuine Icarus Mode 3 CSV from tb_mode3_capture; never fabricate samples."""
import csv
import sys
from pathlib import Path

def main():
    if len(sys.argv) != 3:
        raise SystemExit("Usage: plot_mode3.py mode3_sim.csv mode3_timing.png")
    source, target = map(Path, sys.argv[1:])
    if not source.is_file():
        raise SystemExit("Missing simulation CSV: " + str(source))
    with source.open(newline="") as f:
        rows = list(csv.DictReader(f))
    if not rows:
        raise SystemExit("Empty capture")
    e = [int(r["events_hex"], 16) for r in rows]
    if not all(((v >> 10) & 3) == 3 for v in e):
        raise SystemExit("Not a genuine Mode 3 trace: mitigation bits != 11")
    if not any(v & (1 << 9) for v in e):
        raise SystemExit("No completion: cannot claim a passing Mode 3 run")
    if int(rows[-1]["result_hex"], 16) != 0x13be1:
        raise SystemExit("Unexpected final result")
    try:
        import matplotlib.pyplot as plt
    except ImportError as ex:
        raise SystemExit("Install matplotlib: python -m pip install matplotlib") from ex
    t = [int(r["time_ns"]) for r in rows]
    signals = [
        ("reset_released", 8), ("speculating", 6), ("mem_busy", 5),
        ("squash", 4), ("fill_suppressed", 3), ("refill_beat", 2),
        ("load_miss", 1), ("load_service", 0), ("done", 9),
    ]
    fig, axes = plt.subplots(len(signals) + 1, 1, sharex=True, figsize=(15, 10),
                             gridspec_kw={"height_ratios": [1] * len(signals) + [1.5]})
    for ax, (name, bit) in zip(axes, signals):
        y = [(v >> bit) & 1 for v in e]
        ax.step(t, y, where="post", linewidth=1.5)
        ax.set_ylabel(name, rotation=0, ha="right", va="center", fontsize=9)
        ax.set_yticks([0, 1])
        ax.grid(alpha=0.25)
    axes[-1].step(t, [int(r["cycles"]) for r in rows], where="post", label="cycles")
    axes[-1].step(t, [int(r["retired"]) for r in rows], where="post", label="retired")
    axes[-1].set_ylabel("Counters")
    axes[-1].legend(loc="upper left")
    axes[-1].set_xlabel("Simulation time (ns), 25 MHz clock")
    axes[-1].grid(alpha=0.25)
    fig.suptitle("Cache-Safety Mode 3 — Icarus RTL simulation (NOT physical ILA)")
    fig.tight_layout()
    target.parent.mkdir(parents=True, exist_ok=True)
    fig.savefig(target, dpi=180)
    plt.close(fig)
    print(f"Saved: {target}; samples={len(rows)}; final cycles={rows[-1]['cycles']}")
if __name__ == "__main__":
    main()
