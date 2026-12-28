"""Test cho cham_diem.py. Chạy: cd tools/ai_eval && python -m unittest -v"""
import unittest

from cham_diem import cham, markdown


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


PU = ["PU-DEPTH", "PU-SAG", "PU-PIKE", "PU-TEMPO", "PU-FATIGUE"]


def ev_pu(app, manual, **codes):
    row = {"thoiDiem": "2026-12-11T10:00:00", "exercise": "Push-up", "soLanApp": str(app),
           "soLanDemTay": str(manual), "doTinCay": "0.900", "fps": "24.0", "may": "PC"}
    row.update({c: str(codes.get(c.replace("PU-", "").lower(), 0)) for c in PU})
    return row


def lb_pu(vong, hiep, n, **codes):
    row = {"vong": str(vong), "hiep": str(hiep), "kichBan": "x", "soLanDemTay": str(n), "ghiChu": ""}
    row.update({c: str(codes.get(c.replace("PU-", "").lower(), 0)) for c in PU})
    return row


class ChamDiemPushupTest(unittest.TestCase):
    def setUp(self):
        # Hiệp 1: mỗi mã lỗi rơi vào một trường hợp chấm khác nhau; hiệp 2: đúng chuẩn, app đếm dư 1 lần.
        self.kq = cham(
            [ev_pu(5, 5, depth=4, sag=2, pike=5, tempo=1, fatigue=1), ev_pu(6, 5)],
            [lb_pu(1, 1, 5, depth=5, pike=5, tempo=2, fatigue=1), lb_pu(1, 2, 5)],
            bai="pushup",
        )

    def test_cham_du_5_ma_loi_push_up(self):
        self.assertEqual(list(self.kq["loi"]), PU)
        self.assertEqual(self.kq["loi"]["PU-DEPTH"], {"dung": 4, "boSot": 1, "baoNham": 0, "khongCham": 0})
        self.assertEqual(self.kq["loi"]["PU-SAG"], {"dung": 0, "boSot": 0, "baoNham": 2, "khongCham": 0})
        self.assertEqual(self.kq["loi"]["PU-PIKE"], {"dung": 5, "boSot": 0, "baoNham": 0, "khongCham": 0})
        self.assertEqual(self.kq["loi"]["PU-TEMPO"], {"dung": 0, "boSot": 0, "baoNham": 0, "khongCham": 1})
        self.assertEqual(self.kq["loi"]["PU-FATIGUE"], {"dung": 1, "boSot": 0, "baoNham": 0, "khongCham": 0})

    def test_mae_va_precision_recall_f1(self):
        cs = self.kq["chiSo"]
        self.assertAlmostEqual(cs["mae"], 0.5)
        depth = cs["loi"]["PU-DEPTH"]
        self.assertAlmostEqual(depth["precision"], 1.0)
        self.assertAlmostEqual(depth["recall"], 0.8)
        self.assertAlmostEqual(depth["f1"], 2 * 0.8 / 1.8)
        # Chỉ báo nhầm, không có lỗi thật: precision 0, recall và F1 không xác định.
        self.assertEqual(cs["loi"]["PU-SAG"], {"precision": 0.0, "recall": None, "f1": None})
        self.assertEqual(cs["loi"]["PU-PIKE"], {"precision": 1.0, "recall": 1.0, "f1": 1.0})

    def test_bang_markdown_co_ten_bai_va_cot_chi_so(self):
        text = markdown(self.kq, None)
        self.assertIn("Push-up", text)
        self.assertIn("| Precision | Recall | F1 |", text)
        self.assertIn("MAE: 0.50", text)
        self.assertIn("| PU-DEPTH | lần | 4 | 1 | 0 | 0 | 1.00 | 0.80 | 0.89 |", text)
        self.assertIn("| PU-SAG | lần | 0 | 0 | 2 | 0 | 0.00 | — | — |", text)
        self.assertIn("| PU-FATIGUE | hiệp |", text)

    def test_nhan_push_up_con_trong_bao_loi(self):
        row = lb_pu(1, 1, 5)
        row["PU-PIKE"] = ""
        with self.assertRaisesRegex(ValueError, "dòng 1.*PU-PIKE"):
            cham([ev_pu(5, 5)], [row], bai="pushup")

    def test_bai_khong_ho_tro_bao_loi(self):
        with self.assertRaisesRegex(ValueError, "Bài không hỗ trợ"):
            cham([ev_pu(5, 5)], [lb_pu(1, 1, 5)], bai="lunge")


class EvalVideoRulesTest(unittest.TestCase):
    def test_goc_khong_doi_theo_ti_le_khung_hinh(self):
        from types import SimpleNamespace
        from eval_video import _xy, torso_lean_deg

        for w, h in ((640, 480), (640, 360), (480, 640)):
            at = lambda x, y: _xy(SimpleNamespace(x=x / w, y=y / h), w / h)
            self.assertAlmostEqual(torso_lean_deg(at(300, 100), at(200, 200)), 45, places=6)

    def test_doc_nguong_squat_rules_json(self):
        import json
        from pathlib import Path
        from eval_video import SQUAT_RULES_PATH, analyze_squat_frames

        rules = json.loads(Path(SQUAT_RULES_PATH).read_text(encoding="utf-8"))
        # 1 rep hợp lệ sâu ~90 độ (gối < 100), xuống chậm 1s, thân thẳng, gót chạm sàn.
        # Dùng tọa độ y hướng xuống dưới: hip=(0, 0.3), knee=(0.2, 0.6), ankle=(0.15, 0.9) -> góc gối ~79 độ.
        up = {"ms": 0, "shoulder": (0.0, 0.1), "hip": (0.0, 0.4), "knee": (0.0, 0.65), "ankle": (0.0, 0.9), "heel": (0.0, 0.92), "toe": (0.15, 0.94)}
        mid = {"ms": 200, "shoulder": (0.05, 0.15), "hip": (0.0, 0.45), "knee": (0.15, 0.65), "ankle": (0.05, 0.9), "heel": (0.05, 0.92), "toe": (0.15, 0.94)}
        bot = {"ms": 1200, "shoulder": (0.05, 0.25), "hip": (0.0, 0.55), "knee": (0.25, 0.62), "ankle": (0.05, 0.9), "heel": (0.05, 0.92), "toe": (0.15, 0.94)}
        end = {"ms": 2000, "shoulder": (0.0, 0.1), "hip": (0.0, 0.4), "knee": (0.0, 0.65), "ankle": (0.0, 0.9), "heel": (0.0, 0.92), "toe": (0.15, 0.94)}
        res = analyze_squat_frames([up, mid, bot, end], rules)
        self.assertEqual(res["soLanApp"], 1)
        self.assertEqual(res["SQ-DEPTH"], 0)
        self.assertEqual(res["SQ-TEMPO"], 0)

        # Nhón gót: gót cao hơn mũi chân thêm 0,1, chân dài khoảng 0,6 -> 0,16 (> 0,12 của luat-1.4), ống chân ngả 35°.
        bots = [dict(bot, ms=1200 + 40 * i, heel=(0.05, 0.82)) for i in range(5)]
        for i, b in enumerate(bots):
            b["hip"] = (0.0, 0.55 + 0.001 * i)
        res_heel = analyze_squat_frames([up, mid, *bots, end], rules)
        self.assertEqual(res_heel["SQ-HEEL"], 1)

        # Ống chân gần thẳng đứng thì gót không thể nhấc: điểm khớp đặt sai chỗ, không phải lỗi.
        upright = [dict(b, knee=(0.10, 0.62)) for b in bots]
        self.assertEqual(analyze_squat_frames([up, mid, *upright, end], rules)["SQ-HEEL"], 0)

        # Cả người dịch lên trong ảnh vì máy rung: gót không rời mũi chân nên không phải lỗi.
        shifted = [{k: v if k == "ms" else (v[0], v[1] - 0.1) for k, v in b.items()} for b in bots]
        for b in shifted:
            b["heel"], b["toe"] = (0.05, 0.82), (0.15, 0.84)
        self.assertEqual(analyze_squat_frames([up, mid, *shifted, end], rules)["SQ-HEEL"], 0)


if __name__ == "__main__":
    unittest.main()
