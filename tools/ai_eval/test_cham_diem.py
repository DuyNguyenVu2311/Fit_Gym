"""Test cho cham_diem.py. Chạy: cd tools/ai_eval && python -m unittest -v"""
import unittest

from cham_diem import cham


def ev(app, manual, depth=0, torso=0, heel=0, tempo=0, fatigue=0, conf="0.900", fps="24.0"):
    return {"thoiDiem": "2026-12-10T10:00:00", "soLanApp": str(app), "soLanDemTay": str(manual),
            "SQ-DEPTH": str(depth), "SQ-TORSO": str(torso), "SQ-HEEL": str(heel), "SQ-TEMPO": str(tempo),
            "SQ-FATIGUE": str(fatigue), "doTinCay": conf, "fps": fps, "may": "PC"}


def lb(vong, hiep, n, depth=0, torso=0, heel=0, tempo=0, fatigue=0):
    return {"vong": str(vong), "hiep": str(hiep), "kichBan": "x", "soLanDemTay": str(n),
            "SQ-DEPTH": str(depth), "SQ-TORSO": str(torso), "SQ-HEEL": str(heel), "SQ-TEMPO": str(tempo),
            "SQ-FATIGUE": str(fatigue), "ghiChu": ""}


class ChamDiemTest(unittest.TestCase):
    def test_hiep_sai_dong_nhat_tinh_bat_dung_va_bo_sot_theo_lan(self):
        kq = cham([ev(5, 5, depth=4)], [lb(1, 1, 5, depth=5)])
        self.assertEqual(kq["loi"]["SQ-DEPTH"], {"dung": 4, "boSot": 1, "baoNham": 0, "khongCham": 0})

    def test_hiep_dung_chuan_moi_lan_app_bat_la_bao_nham(self):
        kq = cham([ev(5, 5, torso=2)], [lb(1, 1, 5)])
        self.assertEqual(kq["loi"]["SQ-TORSO"], {"dung": 0, "boSot": 0, "baoNham": 2, "khongCham": 0})

    def test_hiep_lan_lon_khong_cham_ma_loi_do(self):
        kq = cham([ev(5, 5, heel=3)], [lb(1, 1, 5, heel=2)])
        self.assertEqual(kq["loi"]["SQ-HEEL"], {"dung": 0, "boSot": 0, "baoNham": 0, "khongCham": 1})

    def test_app_bat_nhieu_hon_so_lan_that_phan_du_la_bao_nham(self):
        kq = cham([ev(6, 5, tempo=6)], [lb(1, 1, 5, tempo=5)])
        self.assertEqual(kq["loi"]["SQ-TEMPO"], {"dung": 5, "boSot": 0, "baoNham": 1, "khongCham": 0})

    def test_fatigue_cham_theo_hiep(self):
        kq = cham([ev(10, 10, fatigue=1), ev(10, 10, fatigue=1), ev(10, 10), ev(10, 10)],
                  [lb(1, 1, 10, fatigue=1), lb(1, 2, 10), lb(1, 3, 10, fatigue=1), lb(1, 4, 10)])
        self.assertEqual(kq["loi"]["SQ-FATIGUE"], {"dung": 1, "boSot": 1, "baoNham": 1, "khongCham": 0})

    def test_dem_lan(self):
        kq = cham([ev(5, 5), ev(4, 5), ev(7, 5)], [lb(1, 1, 5), lb(1, 2, 5), lb(1, 3, 5)])
        self.assertEqual(kq["dem"], {"soHiep": 3, "hiepDemDung": 1, "tongThat": 15, "tongApp": 16, "saiLechTuyetDoi": 3})

    def test_loc_theo_vong(self):
        kq = cham([ev(5, 5), ev(3, 5)], [lb(1, 1, 5), lb(2, 1, 5)], vong=2)
        self.assertEqual(kq["dem"]["soHiep"], 1)
        self.assertEqual(kq["dem"]["hiepDemDung"], 0)

    def test_do_tin_cay_va_fps(self):
        kq = cham([ev(5, 5, conf="0.800", fps="20.0"), ev(5, 5, conf="0.600", fps="30.0")], [lb(1, 1, 5), lb(1, 2, 5)])
        self.assertAlmostEqual(kq["doTinCay"]["tb"], 0.7)
        self.assertEqual(kq["fps"], {"tb": 25.0, "min": 20.0, "may": ["PC"]})

    def test_so_dong_khac_nhau_bao_loi(self):
        with self.assertRaises(ValueError):
            cham([ev(5, 5)], [lb(1, 1, 5), lb(1, 2, 5)])

    def test_so_lan_dem_tay_lech_giua_hai_file_bao_loi(self):
        with self.assertRaisesRegex(ValueError, "dòng 2"):
            cham([ev(5, 5), ev(5, 6)], [lb(1, 1, 5), lb(1, 2, 5)])

    def test_nhan_loi_vuot_so_lan_bao_loi(self):
        with self.assertRaises(ValueError):
            cham([ev(5, 5)], [lb(1, 1, 5, depth=6)])

    def test_nhan_con_trong_bao_loi_ro_dong(self):
        row = lb(1, 1, 5)
        row["SQ-HEEL"] = ""
        with self.assertRaisesRegex(ValueError, "dòng 1.*chưa điền"):
            cham([ev(5, 5)], [row])


if __name__ == "__main__":
    unittest.main()
