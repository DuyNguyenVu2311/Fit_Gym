import json
import tempfile
import unittest
from pathlib import Path

import cv2
import numpy as np

from tools.visuals.khoa_khung import ASSETS, BACKUP, kiem, khoa, vung_cua

BOX = (300, 150, 660, 600)  # x0, y0, x1, y1: where the lifter may move


def _scene() -> np.ndarray:
    """Light grey studio with a dark machine frame left and right of the lifter box."""
    img = np.full((720, 960, 3), 200, dtype=np.uint8)
    rng = np.random.default_rng(7)  # bolts and plates: the corners a real machine gives the feature matcher
    for _ in range(400):
        x, y, s = int(rng.integers(0, 940)), int(rng.integers(0, 700)), int(rng.integers(5, 14))
        if BOX[0] - 25 < x + s and x < BOX[2] + 25 and BOX[1] - 25 < y + s and y < BOX[3] + 25:
            continue
        cv2.rectangle(img, (x, y), (x + s, y + s), tuple(int(v) for v in rng.integers(20, 130, 3)), -1)
    cv2.rectangle(img, (120, 100), (160, 650), (40, 40, 40), -1)  # left column
    cv2.rectangle(img, (800, 100), (840, 650), (40, 40, 40), -1)  # right column
    cv2.rectangle(img, (60, 650), (900, 700), (30, 30, 30), -1)  # mat
    cv2.line(img, (120, 120), (840, 120), (50, 50, 50), 8)  # top beam
    return img


def _with_lifter(img: np.ndarray, arm_y: int) -> np.ndarray:
    out = img.copy()
    cv2.rectangle(out, (440, 250), (520, 560), (150, 150, 150), -1)  # body
    cv2.rectangle(out, (340, arm_y), (620, arm_y + 20), (60, 60, 200), -1)  # arms
    return out


class KhoaKhungTests(unittest.TestCase):
    def test_outside_the_box_is_the_base_pixel_for_pixel_and_inside_is_the_new_pose(self) -> None:
        base = _with_lifter(_scene(), 300)
        drifted = _scene()
        drifted[:, :, :] = np.clip(drifted.astype(int) + 12, 0, 255).astype(np.uint8)  # Gemini re-lit the room
        new = _with_lifter(drifted, 420)
        out = khoa(base, new, [BOX], feather=12)
        outside = np.ones(base.shape[:2], bool)
        outside[BOX[1] - 12 : BOX[3] + 12, BOX[0] - 12 : BOX[2] + 12] = False
        self.assertTrue(np.array_equal(out[outside], base[outside]))
        self.assertTrue(np.array_equal(out[425, 480], new[425, 480]))  # new arm position

    def test_a_shifted_new_phase_is_moved_back_onto_the_base_frame_first(self) -> None:
        base = _with_lifter(_scene(), 300)
        new = _with_lifter(_scene(), 420)
        moved = cv2.warpAffine(new, np.float32([[1, 0, 9], [0, 1, -6]]), (960, 720), borderValue=(200, 200, 200))
        out = khoa(base, moved, [BOX], feather=12)
        # The body edge (x=440) is back where it was, so the lifter stays on the machine.
        self.assertLess(abs(int(out[400, 438, 0]) - 200), 5)
        self.assertLess(abs(int(out[400, 442, 0]) - 150), 5)
        self.assertTrue(kiem(base, out, [BOX])["dat"])

    def test_kiem_fails_when_the_machine_inside_the_box_does_not_match_the_base(self) -> None:
        base = _with_lifter(_scene(), 300)
        new = _with_lifter(_scene(), 420)
        cv2.rectangle(new, (300, 150), (330, 600), (20, 20, 20), -1)  # a new machine post at the box edge
        result = kiem(base, khoa(base, new, [BOX], feather=12), [BOX])
        self.assertFalse(result["dat"])
        self.assertGreater(result["vien"], 12)

    def test_kiem_passes_a_clean_pair_and_reports_zero_outside(self) -> None:
        base = _with_lifter(_scene(), 300)
        result = kiem(base, khoa(base, _with_lifter(_scene(), 420), [BOX], feather=12), [BOX])
        self.assertTrue(result["dat"])
        self.assertEqual(result["ngoai"], 0.0)

    def test_kiem_reports_a_machine_drawn_three_percent_larger(self) -> None:
        base = _with_lifter(_scene(), 300)
        bigger = cv2.warpAffine(base, np.float32([[1.03, 0, -14.4], [0, 1.03, -10.8]]), (960, 720), borderValue=(200, 200, 200))
        result = kiem(base, bigger, [BOX])
        self.assertFalse(result["dat"])
        self.assertAlmostEqual(result["ti_le"], 1.03, delta=0.005)
        self.assertGreater(result["dich"], 10)

    def test_kiem_reports_a_machine_stretched_sideways(self) -> None:
        base = _with_lifter(_scene(), 300)
        wider = cv2.warpAffine(base, np.float32([[1.02, 0, -9.6], [0, 1, 0]]), (960, 720), borderValue=(200, 200, 200))
        result = kiem(base, wider, [BOX])
        self.assertFalse(result["dat"])
        self.assertAlmostEqual(result["meo"], 0.02, delta=0.005)

    def test_khoa_undoes_scale_and_a_wrong_output_size_without_squashing_the_lifter(self) -> None:
        base = _with_lifter(_scene(), 300)
        new = _with_lifter(_scene(), 420)
        bigger = cv2.warpAffine(new, np.float32([[1.03, 0, -14.4], [0, 1.03, -10.8]]), (960, 720), borderValue=(200, 200, 200))
        square = cv2.resize(new, (1024, 1024), interpolation=cv2.INTER_AREA)  # Gemini answered 1:1
        for gemini in (bigger, square):
            out = khoa(base, gemini, [BOX], feather=12)
            self.assertLess(abs(int(out[400, 436, 0]) - 200), 6)  # body edge back at x=440
            self.assertLess(abs(int(out[400, 444, 0]) - 150), 6)
            self.assertLess(abs(int(out[430, 400, 2]) - 200), 25)  # arms still at y=420..440
            self.assertTrue(kiem(base, out, [BOX])["dat"])

    def test_khoa_locks_a_bare_studio_gemini_kept_at_its_own_resolution(self) -> None:
        # Barbell lifts: only a plain backdrop and a mat outside the lifter, too few corners to fit on.
        def studio(arm_y: int) -> np.ndarray:
            img = np.full((720, 960, 3), 170, dtype=np.uint8)
            cv2.fillPoly(img, [np.int32([[0, 690], [300, 560], [960, 600], [960, 720], [0, 720]])], (35, 35, 35))
            return _with_lifter(img, arm_y)

        base = studio(300)
        gemini = cv2.resize(studio(420), (2336, 1751), interpolation=cv2.INTER_CUBIC)  # Gemini's size, same frame
        out = khoa(base, gemini, [BOX], feather=12)
        self.assertLess(abs(int(out[430, 400, 2]) - 200), 25)  # new arms at y=420..440
        self.assertLess(abs(int(out[400, 436, 0]) - 170), 6)  # body edge still at x=440
        self.assertTrue(kiem(base, out, [BOX])["dat"])

    def test_kiem_ignores_the_seam_between_two_touching_boxes(self) -> None:
        base = _with_lifter(_scene(), 300)
        top, bottom = (BOX[0], BOX[1], BOX[2], 330), (BOX[0], 330, BOX[2], BOX[3])  # the arms cross y=330
        result = kiem(base, khoa(base, _with_lifter(_scene(), 320), [top, bottom], feather=12), [top, bottom])
        self.assertTrue(result["dat"], result)

    def test_kiem_without_boxes_is_not_fooled_by_the_moving_lifter(self) -> None:
        base = _with_lifter(_scene(), 200)
        result = kiem(base, _with_lifter(_scene(), 480), [])
        self.assertLessEqual(result["dich"], 1.0, result)
        self.assertLess(result["meo"], 0.002, result)

    def test_kiem_without_boxes_still_sees_a_zoomed_machine(self) -> None:
        base = _with_lifter(_scene(), 200)
        moved = cv2.warpAffine(_with_lifter(_scene(), 480), np.float32([[1.03, 0, -14.4], [0, 1.03, -10.8]]), (960, 720), borderValue=(200, 200, 200))
        self.assertAlmostEqual(kiem(base, moved, [])["ti_le"], 1.03, delta=0.005)

    def test_lech_net_is_how_far_the_machine_lines_sit_apart(self) -> None:
        base = _with_lifter(_scene(), 300)
        self.assertEqual(kiem(base, _with_lifter(_scene(), 420), [BOX])["lech_net"], 0.0)
        moved = cv2.warpAffine(_with_lifter(_scene(), 420), np.float32([[1, 0, 5], [0, 1, 0]]), (960, 720), borderValue=(200, 200, 200))
        result = kiem(base, moved, [BOX])
        # Distance to the nearest line sees only the offset across a line: upright edges sit 5 px apart,
        # level edges still overlap, so the median lands between them and never above the real move.
        self.assertGreater(result["lech_net"], 1.0)
        self.assertLessEqual(result["lech_net"], 5.5)
        self.assertFalse(result["dat"])

    def test_real_barbell_bench_press_frame_is_not_dragged_by_the_moving_bar(self) -> None:
        # Regression: ECC on all pixels followed the bar and reported a 125 px move for a rack that does not move.
        base, img = (cv2.imread(str(ASSETS / f"barbellBenchPress_{p}.png")) for p in ("stretch", "contract"))
        result = kiem(base, img, [])
        self.assertLessEqual(result["dich"], 1.0, result)
        self.assertLessEqual(result["lech_net"], 1.0, result)

    @unittest.skipUnless((BACKUP / "calfRaise_contract.png").exists(), "the old Gemini contract is only kept locally")
    def test_real_calf_raise_machine_is_reported_narrower(self) -> None:
        # Hand measure on the old Gemini contract (now replaced): the mat is 603 px wide in stretch, 575 px in it.
        base = cv2.imread(str(ASSETS / "calfRaise_stretch.png"))
        img = cv2.imread(str(BACKUP / "calfRaise_contract.png"))
        result = kiem(base, img, vung_cua("calfRaise")[1])
        self.assertGreater(result["meo"], 0.03, result)
        self.assertFalse(result["dat"])

    def test_reads_the_moving_boxes_and_base_phase_from_phase_targets(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "phase_targets.json"
            path.write_text(json.dumps({"exercises": {"calfRaise": {"pha_goc": "stretch", "vung_dong": [[1, 2, 3, 4]]}}}), "utf-8")
            self.assertEqual(vung_cua("calfRaise", path), ("stretch", [(1, 2, 3, 4)]))
            with self.assertRaises(KeyError):
                vung_cua("squat", path)


if __name__ == "__main__":
    unittest.main()
