import unittest

import numpy as np

from tools.visuals.make_body_map import cutout, red_mask, shift_between


class BodyMapTest(unittest.TestCase):
    def test_red_mask_keeps_only_painted_red(self):
        colours = [(211, 47, 47), (150, 30, 30), (154, 154, 154), (245, 124, 0), (230, 230, 230)]
        px = np.concatenate([np.full((8, 8, 3), c, np.uint8) for c in colours], 1)  # 8x8 blocks: blur stays inside
        self.assertEqual([bool(red_mask(px)[4, 8 * i + 4] > 0) for i in range(5)], [True, True, False, False, False])

    def test_cutout_is_grey_shading_with_mask_alpha(self):
        px = np.zeros((2, 2, 3), np.uint8)
        px[0, 0] = (211, 47, 47)
        out = cutout(px, red_mask(px))
        self.assertEqual(out.shape, (2, 2, 4))
        self.assertTrue(out[0, 0, 0] == out[0, 0, 1] == out[0, 0, 2] > 200, "shading must be a bright grey to tint")
        self.assertEqual(out[1, 1, 3], 0)

    def test_shift_between_finds_a_moved_figure(self):
        base = np.zeros((64, 64), np.float32)
        base[20:40, 20:30] = 1
        moved = np.roll(base, (3, -2), (0, 1))
        dy, dx = shift_between(base, moved)
        self.assertEqual((round(dy), round(dx)), (3, -2))


if __name__ == "__main__":
    unittest.main()
