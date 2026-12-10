"""Unit tests for tools/designations.py. Run with: python3 -m unittest discover tools"""
import unittest

from designations import bayer_letters, designation, line_stars


def star(bayer="", flam="", con="", hd=""):
    return {"bayer": bayer, "flam": flam, "con": con, "hd": hd}


class BayerLettersTests(unittest.TestCase):
    def test_plain_letter(self):
        self.assertEqual(bayer_letters("Alp"), "α")

    def test_numbered_letter_uses_superscript(self):
        self.assertEqual(bayer_letters("Xi-2"), "ξ²")

    def test_unknown_letter_is_empty(self):
        self.assertEqual(bayer_letters("Zzz"), "")


class DesignationTests(unittest.TestCase):
    def test_prefers_bayer(self):
        self.assertEqual(designation(star("Eps", "73", "Cet", "1"), 5), "ε Ceti")

    def test_falls_back_to_flamsteed(self):
        self.assertEqual(designation(star("", "16", "Per", "1"), 5), "16 Persei")

    def test_falls_back_to_hd_then_hip(self):
        self.assertEqual(designation(star(hd="33564"), 25110), "HD 33564")
        self.assertEqual(designation(star(), 25110), "HIP 25110")


class LineStarsTests(unittest.TestCase):
    def test_includes_ends_junctions_and_middles(self):
        self.assertEqual(line_stars(["Test\t1 2 3 4", "Test\t3 5"]), {1, 2, 3, 4, 5})

    def test_drops_segments_with_a_missing_star(self):
        self.assertEqual(line_stars(["Gap\t1 2 3 4 5"], present={1, 2, 4, 5}), {1, 2, 4, 5})

    def test_ignores_repeated_star(self):
        self.assertEqual(line_stars(["Dup\t1 1"]), set())


if __name__ == "__main__":
    unittest.main()
