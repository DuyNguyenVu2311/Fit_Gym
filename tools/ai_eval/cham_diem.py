"""Chấm kết quả AI Squat: so ai_eval.csv (app ghi, mỗi dòng một hiệp) với nhan_tay.csv (người gán nhãn).

Chạy:  python cham_diem.py <ai_eval.csv> <nhan_tay.csv> [--vong 2] [--out ket_qua.md]

Ghép hai file theo thứ tự dòng: dòng i của ai_eval.csv là hiệp ở dòng i của nhan_tay.csv.
App chỉ ghi SỐ lần bị bắt theo từng mã lỗi, không ghi lần nào, nên chỉ chấm được hiệp làm đồng nhất:
nhãn của một mã lỗi phải là 0 (mọi lần đúng) hoặc bằng soLanDemTay (mọi lần mắc lỗi đó); giá trị khác thì
mã lỗi đó của hiệp được ghi "không chấm". SQ-FATIGUE chấm theo hiệp (nhãn 0 hoặc 1).
"""
import argparse
import csv
import sys

PER_REP = ["SQ-DEPTH", "SQ-TORSO", "SQ-HEEL", "SQ-TEMPO"]
PER_SET = "SQ-FATIGUE"


def cham(eval_rows, label_rows, vong=None):
    if len(eval_rows) != len(label_rows):
        raise ValueError(f"ai_eval.csv có {len(eval_rows)} dòng, nhan_tay.csv có {len(label_rows)} dòng")
    pairs = []
    for i, (e, l) in enumerate(zip(eval_rows, label_rows), 1):
        blank = [c for c in ["soLanDemTay", *PER_REP, PER_SET] if not (l.get(c) or "").strip()]
        if blank:
            raise ValueError(f"dòng {i} của nhan_tay.csv chưa điền: {', '.join(blank)}")
        n = int(l["soLanDemTay"])
        if e["soLanDemTay"] and int(e["soLanDemTay"]) != n:
            raise ValueError(f"dòng {i}: số lần đếm tay trong app ({e['soLanDemTay']}) khác nhan_tay.csv ({n})")
        for code in PER_REP:
            if not 0 <= int(l[code]) <= n:
                raise ValueError(f"dòng {i}: nhãn {code}={l[code]} ngoài khoảng 0..{n}")
        if l[PER_SET] not in ("0", "1"):
            raise ValueError(f"dòng {i}: nhãn {PER_SET} phải là 0 hoặc 1")
        if vong is None or int(l["vong"]) == vong:
            pairs.append((e, l, n))

    loi = {c: {"dung": 0, "boSot": 0, "baoNham": 0, "khongCham": 0} for c in PER_REP + [PER_SET]}
    for e, l, n in pairs:
        for code in PER_REP:
            that, app, k = int(l[code]), int(e[code]), loi[code]
            if that == 0:
                k["baoNham"] += app
            elif that == n:
                k["dung"] += min(app, n)
                k["boSot"] += n - min(app, n)
                k["baoNham"] += max(0, app - n)
            else:
                k["khongCham"] += 1
        that, app, k = l[PER_SET] == "1", e[PER_SET] != "0", loi[PER_SET]
        if that and app:
            k["dung"] += 1
        elif that:
            k["boSot"] += 1
        elif app:
            k["baoNham"] += 1

    real = [n for _, _, n in pairs]
    app = [int(e["soLanApp"]) for e, _, _ in pairs]
    conf = [float(e["doTinCay"]) for e, _, _ in pairs]
    fps = [float(e["fps"]) for e, _, _ in pairs]
    return {
        "dem": {"soHiep": len(pairs), "hiepDemDung": sum(a == r for a, r in zip(app, real)),
                "tongThat": sum(real), "tongApp": sum(app), "saiLechTuyetDoi": sum(abs(a - r) for a, r in zip(app, real))},
        "loi": loi,
        "doTinCay": {"tb": sum(conf) / len(conf) if conf else None, "min": min(conf, default=None)},
        "fps": {"tb": sum(fps) / len(fps) if fps else None, "min": min(fps, default=None),
                "may": sorted({e["may"] for e, _, _ in pairs})},
    }


def markdown(kq, vong):
    d = kq["dem"]
    out = [f"## Kết quả chấm AI Squat{f' vòng {vong}' if vong else ''} (thử nghiệm)", "",
           f"- Số hiệp: {d['soHiep']}. Hiệp app đếm đúng số lần: {d['hiepDemDung']}/{d['soHiep']}.",
           f"- Tổng số lần thật (đếm tay): {d['tongThat']}; app đếm: {d['tongApp']}; tổng sai lệch tuyệt đối: {d['saiLechTuyetDoi']}."]
    if d["soHiep"]:
        out += [f"- Độ tin cậy khớp trung bình: {kq['doTinCay']['tb']:.3f} (thấp nhất {kq['doTinCay']['min']:.3f}).",
                f"- FPS trung bình: {kq['fps']['tb']:.1f} (thấp nhất {kq['fps']['min']:.1f}); máy: {', '.join(kq['fps']['may'])}."]
    out += ["", "| Mã lỗi | Đơn vị | Bắt đúng | Bỏ sót | Báo nhầm | Hiệp không chấm |", "|---|---|---|---|---|---|"]
    for code, k in kq["loi"].items():
        out.append(f"| {code} | {'hiệp' if code == PER_SET else 'lần'} | {k['dung']} | {k['boSot']} | {k['baoNham']} | {k['khongCham']} |")
    return "\n".join(out) + "\n"


def doc(path):
    with open(path, encoding="utf-8-sig", newline="") as f:
        return list(csv.DictReader(f))


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    p = argparse.ArgumentParser()
    p.add_argument("ai_eval")
    p.add_argument("nhan_tay")
    p.add_argument("--vong", type=int)
    p.add_argument("--out")
    a = p.parse_args()
    text = markdown(cham(doc(a.ai_eval), doc(a.nhan_tay), a.vong), a.vong)
    if a.out:
        with open(a.out, "w", encoding="utf-8") as f:
            f.write(text)
    print(text)


if __name__ == "__main__":
    main()
