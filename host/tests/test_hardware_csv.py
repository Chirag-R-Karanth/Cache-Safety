import csv
import io
import unittest

from host.hardware_csv import COLUMNS, read_hardware_csv


class HardwareCsvTests(unittest.TestCase):
    def encode(self, *rows):
        output = io.StringIO()
        writer = csv.DictWriter(output, fieldnames=COLUMNS)
        writer.writeheader()
        writer.writerows(rows)
        return output.getvalue().encode("utf-8-sig")

    def setUp(self):
        # Fabricated input for parser testing only.
        self.row = dict(zip(COLUMNS, (
            "hardware_ila", "parser-test", "a" * 64, "b" * 64, "25000000",
            "2", "17", "8", "4", "1", "01234567", "7",
        )))

    def test_valid_completion_row(self):
        [row] = read_hardware_csv(self.encode(self.row))
        self.assertEqual(row["cycles"], 17)
        self.assertEqual(row["mode"], 2)
        self.assertEqual(row["result_hex"], "01234567")

    def test_invalid_provenance_and_values(self):
        for field, value in {
            "source": "simulation", "mode": "4", "clock_hz": "125000000",
            "cycles": "0", "retired": "18", "led_mask": "16",
            "bitstream_sha256": "invalid", "result_hex": "<script>",
        }.items():
            with self.subTest(field=field), self.assertRaisesRegex(ValueError, "Row 2"):
                read_hardware_csv(self.encode({**self.row, field: value}))

    def test_duplicate_ids_and_empty_data(self):
        with self.assertRaisesRegex(ValueError, "must be unique"):
            read_hardware_csv(self.encode(self.row, self.row))
        with self.assertRaisesRegex(ValueError, "no hardware measurements"):
            read_hardware_csv(self.encode())


if __name__ == "__main__":
    unittest.main()
