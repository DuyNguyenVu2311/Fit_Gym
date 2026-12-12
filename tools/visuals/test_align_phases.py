import tempfile
import unittest
from pathlib import Path
import cv2
import numpy as np

from tools.visuals.align_phases import TARGET_SIZE, align_image


class AlignPhasesTests(unittest.TestCase):
    def test_aligns_shifted_floor_anchor_within_two_pixels_and_keeps_size(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            anchor = np.full((720, 960, 3), (24, 21, 20), dtype=np.uint8)
            # Draw textured floor mat + feet markers in lower 35% (y >= 468)
            cv2.rectangle(anchor, (260, 520), (700, 680), (65, 62, 60), -1)
            cv2.circle(anchor, (420, 610), 18, (180, 180, 180), -1)
            cv2.circle(anchor, (540, 610), 18, (180, 180, 180), -1)
            cv2.line(anchor, (300, 560), (660, 650), (110, 110, 110), 3)

            # Shift target by (+12, -8) px
            shift_m = np.array([[1.0, 0.0, 12.0], [0.0, 1.0, -8.0]], dtype=np.float32)
            shifted = cv2.warpAffine(
                anchor,
                shift_m,
                TARGET_SIZE,
                borderMode=cv2.BORDER_CONSTANT,
                borderValue=(24, 21, 20),
            )

            anchor_path = root / "squat_stretch.png"
            target_path = root / "squat_mid.png"
            out_path = root / "squat_mid_aligned.png"
            cv2.imwrite(str(anchor_path), anchor)
            cv2.imwrite(str(target_path), shifted)

            dx, dy = align_image(anchor_path, target_path, out_path)
            aligned = cv2.imread(str(out_path))

            self.assertEqual((aligned.shape[1], aligned.shape[0]), TARGET_SIZE)
            # Recovered shift should be close to (+12, -8)
            self.assertLess(abs(dx - 12.0), 2.0)
            self.assertLess(abs(dy - (-8.0)), 2.0)
            mae = float(np.mean(np.abs(aligned[500:680, 260:700].astype(np.float32) - anchor[500:680, 260:700].astype(np.float32))))
            self.assertLess(mae, 3.0)


if __name__ == "__main__":
    unittest.main()
