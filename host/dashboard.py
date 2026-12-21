# Cache-Safety dashboard — Phase 8.
#
# Streamlit + Plotly dashboard for the Spectre v1 / Meltdown demonstration.
#
# Supports the legacy overlay, saved simulation and standalone ILA CSV import.
# Run with: streamlit run host/dashboard.py
from __future__ import annotations

import argparse
import csv
import pathlib
import sys
from html import escape

import plotly.graph_objects as go
import plotly.io as pio

ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

from host.hardware_csv import COLUMNS, MAX_BYTES, read_hardware_csv  # noqa: E402
from host.pynq_overlay import PynqOverlay  # noqa: E402


# ---------------------------------------------------------------- figure helpers
def signature_figure(latencies: list[int], secret: int | None) -> go.Figure:
    """Probe-latency signature: dip at the secret byte."""
    xs = list(range(len(latencies)))
    fig = go.Figure()
    fig.add_trace(
        go.Scatter(
            x=xs,
            y=latencies,
            mode="lines",
            name="reload latency (cycles)",
            line=dict(color="#3556a8", width=1.2),
        )
    )
    if secret is not None and 0 <= secret < len(latencies):
        fig.add_trace(go.Scatter(
            x=[secret], y=[latencies[secret]], mode="markers",
            name=f"recorded synthetic input = {secret}",
            marker=dict(color="#c62828", size=10),
        ))
    fig.update_layout(
        title="Spectre v1 Flush+Reload signature (trial 0)",
        xaxis_title="Probe byte value b (probe[b] line)",
        yaxis_title="Reload latency (mcycle)",
        xaxis=dict(range=[-4, 259]),
        height=420,
        margin=dict(l=60, r=20, t=60, b=60),
        legend=dict(orientation="h", yanchor="bottom", y=1.02, xanchor="right", x=1),
    )
    return fig


def mitigation_figure(rows: list[dict]) -> go.Figure:
    """Leakage-vs-overhead scatter: x = IPC overhead %, y = leak yes/no."""
    fig = go.Figure()
    for name, marker, color in (
        ("Spectre v1", "circle", "#3556a8"),
        ("Meltdown", "square", "#c62828"),
    ):
        sub = [r for r in rows if r["attack"] == name]
        xs = [r["ipc_overhead_pct"] for r in sub]
        ys = [1 if r["leak"] == "yes" else 0 for r in sub]
        fig.add_trace(
            go.Scatter(
                x=xs,
                y=ys,
                mode="markers+text",
                name=name,
                text=[r["mitigation"] for r in sub],
                textposition="top center",
                textfont=dict(size=9),
                marker=dict(symbol=marker, size=12, color=color),
            )
        )
    fig.add_hline(y=0.5, line_dash="dash", line_color="gray", opacity=0.5)
    fig.update_layout(
        title="Mitigation comparison: leakage vs IPC overhead",
        xaxis_title="IPC overhead vs baseline (%)",
        yaxis_title="Side-channel leak",
        yaxis=dict(tickmode="array", tickvals=[0, 1], ticktext=["no", "yes"]),
        height=420,
        margin=dict(l=60, r=20, t=60, b=60),
        legend=dict(orientation="h", yanchor="bottom", y=1.02, xanchor="right", x=1),
    )
    return fig


HARDWARE_NOTE = (
    "Imported ILA measurements of the synthetic standalone workload. "
    "Capture provenance and independent validation are supplied by the operator."
)


def legacy_data(overlay: PynqOverlay) -> tuple[list[int], str, int | None, list[dict]]:
    timings, source = overlay.probe_timings_with_source(base=0x1000, count=256)
    artifacts = overlay.saved_artifacts()
    secret = 183 if source == "Synthetic fallback" else None
    recovery = artifacts["spectre_recovery"]
    if source == "Saved RTL simulation" and recovery.is_file():
        try:
            with recovery.open(newline="") as stream:
                secret = next((int(row["secret"]) for row in csv.DictReader(stream)
                               if int(row["trial"]) == 0), None)
        except (OSError, KeyError, ValueError):
            pass
    comparison = artifacts["mitigations_comparison"]
    rows = []
    if comparison.is_file():
        with comparison.open(newline="") as stream:
            rows = list(csv.DictReader(stream))
    return timings, source, secret, rows


def hardware_figure(rows: list[dict]) -> go.Figure:
    fig = go.Figure(go.Bar(
        x=[row["capture_id"] for row in rows],
        y=[row["cycles"] for row in rows],
        text=[f"switch mode {row['mode']}" for row in rows],
    ))
    fig.update_layout(xaxis_title="ILA capture", yaxis_title="Cycles to result write")
    return fig


def show_hardware(st) -> None:
    st.subheader("Standalone PYNQ-Z2 measurements")
    st.caption(HARDWARE_NOTE)
    upload = st.file_uploader("Upload a hardware measurement CSV", type=["csv"])
    if upload is None:
        st.info("No hardware measurements loaded. See fpga/README.md for capture and CSV instructions.")
        return
    try:
        rows = read_hardware_csv(upload.getvalue())
    except ValueError as error:
        st.error(str(error))
        return
    st.plotly_chart(hardware_figure(rows), use_container_width=True)
    st.dataframe(rows, hide_index=True, use_container_width=True)


# ----------------------------------------------------------------------- Streamlit
def run_streamlit() -> None:
    try:
        import streamlit as st  # type: ignore
    except ImportError:  # pragma: no cover - streamlit always present here
        print("streamlit not installed; use --export instead", file=sys.stderr)
        sys.exit(2)

    st.set_page_config(page_title="Cache-Safety — Spectre/Meltdown dashboard",
                       layout="wide")
    st.title("Cache-Safety — Spectre v1 & Meltdown demonstration")
    st.caption("Educational project. Synthetic victim/secret only — do not target "
               "real machines or real secrets.")

    source_view = st.sidebar.radio("Data view", ("Simulation and legacy overlay",
                                                "Standalone hardware CSV"))
    if source_view == "Standalone hardware CSV":
        show_hardware(st)
        return

    overlay = PynqOverlay()
    timings, source, secret, rows = legacy_data(overlay)
    st.subheader("Spectre v1 — Flush+Reload signature (trial 0)")
    st.caption(f"Data source: {source}")
    st.plotly_chart(signature_figure(timings, secret), use_container_width=True)

    st.subheader("Phase 7 — Mitigation comparison (leakage vs IPC overhead)")
    st.caption("Data source: saved RTL simulation")
    if rows:
        st.plotly_chart(mitigation_figure(rows), use_container_width=True)
        st.dataframe(
            rows,
            column_config={
                "leak": st.column_config.TextColumn("Leak"),
                "ipc_overhead_pct": st.column_config.NumberColumn("IPC overhead %", format="%.2f"),
            },
            hide_index=True,
            use_container_width=True,
        )
    else:
        st.info("Run `python3 scripts/mitigation_report.py` to regenerate "
                "`results/mitigations/comparison.csv`.")

    # ---- artifacts ----
    st.subheader("Saved experiment artifacts")
    arts = overlay.saved_artifacts()
    cols = st.columns(len(arts))
    for col, (label, path) in zip(cols, arts.items()):
        with col:
            if path.exists():
                st.markdown(f"**{label}**")
                if path.suffix == ".svg":
                    st.image(str(path))
                else:
                    st.write(str(path))
            else:
                st.markdown(f"**{label}** — not found")

    st.markdown("---")
    st.markdown("See `docs/results.md` for per-phase charts and interpretations.")


# ---------------------------------------------------------------- offline export
def export_html(out: pathlib.Path) -> None:
    """Export a self-contained HTML dashboard (no Streamlit required)."""
    overlay = PynqOverlay()
    timings, source, secret, rows = legacy_data(overlay)

    html = (
        "<html><head><meta charset='utf-8'><title>Cache-Safety Dashboard</title>"
        "<style>body{font-family:sans-serif;margin:24px;} "
        "h1{color:#1a237e;} h2{color:#3556a8;} "
        ".card{border:1px solid #ddd;border-radius:8px;padding:16px;margin:16px 0;} "
        "table{border-collapse:collapse;width:100%;} "
        "th,td{border:1px solid #ddd;padding:6px;text-align:left;} "
        "th{background:#e8eaf6;}</style></head><body>"
        "<h1>Cache-Safety — Spectre v1 &amp; Meltdown dashboard</h1>"
        f"<p><b>Data source:</b> {source}</p>"
        "<div class='card'><h2>Spectre v1 — Flush+Reload signature (trial 0)</h2>"
        + pio.to_html(signature_figure(timings, secret),
                      full_html=False, include_plotlyjs=True)
        + "</div><div class='card'><h2>Phase 7 — Mitigation comparison</h2>"
        "<p>Data source: saved RTL simulation</p>"
        + pio.to_html(mitigation_figure(rows), full_html=False, include_plotlyjs=False)
        + "<table><tr><th>Attack</th><th>Mitigation</th><th>Leak</th>"
        "<th>IPC</th><th>Overhead %</th></tr>"
        + "".join(
            f"<tr><td>{r['attack']}</td><td>{r['mitigation']}</td>"
            f"<td>{r['leak']}</td><td>{r['ipc']}</td><td>{r['ipc_overhead_pct']}</td></tr>"
            for r in rows
        )
        + "</table>"
        + "</div>"
        "</body></html>"
    )
    out.write_text(html)
    print(f"Wrote {out}")


def export_hardware_html(source: pathlib.Path, out: pathlib.Path) -> None:
    with source.open("rb") as stream:
        rows = read_hardware_csv(stream.read(MAX_BYTES + 1))
    header = "".join(f"<th>{column}</th>" for column in COLUMNS)
    body = "".join(
        "<tr>" + "".join(f"<td>{escape(str(row[column]))}</td>"
                         for column in COLUMNS) + "</tr>"
        for row in rows
    )
    plot = pio.to_html(hardware_figure(rows), full_html=False, include_plotlyjs=True)
    out.write_text(
        "<!doctype html><meta charset='utf-8'><title>Standalone PYNQ-Z2 measurements</title>"
        f"<h1>Standalone PYNQ-Z2 measurements</h1><p>{HARDWARE_NOTE}</p>"
        f"{plot}<table><thead><tr>{header}</tr></thead><tbody>{body}</tbody></table>",
        encoding="utf-8",
    )
    print(f"Wrote {out}")


def main() -> None:
    p = argparse.ArgumentParser(description="Cache-Safety dashboard")
    p.add_argument("--export", metavar="HTML", type=pathlib.Path,
                   help="export self-contained HTML dashboard and exit")
    p.add_argument("--hardware-csv", metavar="CSV", type=pathlib.Path,
                   help="export imported standalone measurements (requires --export)")
    a = p.parse_args()
    if a.hardware_csv is not None:
        if a.export is None:
            p.error("--hardware-csv requires --export")
        try:
            export_hardware_html(a.hardware_csv, a.export)
        except (OSError, ValueError) as error:
            p.error(str(error))
    elif a.export is not None:
        export_html(a.export)
    else:
        run_streamlit()


if __name__ == "__main__":
    main()
