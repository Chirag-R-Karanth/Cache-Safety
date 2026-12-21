"""Import completed standalone PYNQ-Z2 runs recorded with Hardware Manager."""
from __future__ import annotations

import csv
import io
import re

COLUMNS = (
    "source", "capture_id", "capture_sha256", "bitstream_sha256", "clock_hz",
    "mode", "cycles", "retired", "load_services", "load_misses", "result_hex",
    "led_mask",
)
MAX_BYTES = 2_000_000
SHA256 = re.compile(r"[0-9a-fA-F]{64}")
CAPTURE_ID = re.compile(r"[a-zA-Z0-9_.-]{1,100}")


def _uint(value: str, maximum: int) -> int:
    if not re.fullmatch(r"[0-9]{1,10}", value) or int(value) > maximum:
        raise ValueError(f"expected an integer between 0 and {maximum}")
    return int(value)


def read_hardware_csv(data: bytes) -> list[dict[str, str | int]]:
    """Validate canonical completion rows. File provenance is operator supplied."""
    if len(data) > MAX_BYTES:
        raise ValueError(f"CSV exceeds {MAX_BYTES} bytes")
    try:
        reader = csv.DictReader(io.StringIO(data.decode("utf-8-sig"), newline=""), strict=True)
        if tuple(reader.fieldnames or ()) != COLUMNS:
            raise ValueError("expected columns " + ",".join(COLUMNS))
        rows: list[dict[str, str | int]] = []
        captures: set[str] = set()
        for row in reader:
            try:
                if None in row or None in row.values():
                    raise ValueError("wrong number of columns")
                if row["source"] != "hardware_ila":
                    raise ValueError("source must be hardware_ila")
                capture = row["capture_id"]
                if not CAPTURE_ID.fullmatch(capture) or capture in captures:
                    raise ValueError("capture_id must be unique and contain only letters, digits, _, . or -")
                for field in ("capture_sha256", "bitstream_sha256"):
                    if not SHA256.fullmatch(row[field]):
                        raise ValueError(f"{field} must be a SHA-256 digest")
                if not re.fullmatch(r"[0-9a-fA-F]{8}", row["result_hex"]):
                    raise ValueError("result_hex must contain eight hex digits")
                clock_hz = _uint(row["clock_hz"], 25_000_000)
                if clock_hz != 25_000_000:
                    raise ValueError("clock_hz must be 25000000")
                mode = _uint(row["mode"], 3)
                cycles = _uint(row["cycles"], 0xFFFFFFFF)
                counters = {
                    name: _uint(row[name], cycles)
                    for name in ("retired", "load_services", "load_misses")
                }
                if cycles == 0:
                    raise ValueError("cycles must be positive")
                led_mask = _uint(row["led_mask"], 15)
            except ValueError as error:
                raise ValueError(f"Row {reader.line_num}: {error}") from error
            captures.add(capture)
            rows.append({
                **row, "clock_hz": clock_hz, "mode": mode, "cycles": cycles,
                **counters, "led_mask": led_mask,
            })
    except csv.Error as error:
        raise ValueError(f"Malformed CSV: {error}") from error
    if not rows:
        raise ValueError("CSV contains no hardware measurements")
    return rows
