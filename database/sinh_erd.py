"""Sinh ERD mẫu (Mermaid + danh sách quan hệ) từ metadata thật của FitGymDev, làm bản nháp để vẽ lại bằng StarUML.
Chạy: python database/sinh_erd.py  ->  BaoCao/MinhChung_CuoiKy/08_ERD_mau.md
"""
import sys

from sinh_tu_dien_du_lieu import OUT, TABLE_DESC, load_meta


# AspNetUsers giữ lại vì HOI_VIEN/NHAN_VIEN trỏ tới; 6 bảng Identity phụ chỉ liệt kê.
def keep(name):
    return not name.startswith("AspNet") or name == "AspNetUsers"


def relations(meta):
    names = {t["bang"] for t in meta if keep(t["bang"])}
    out = []
    for t in meta:
        if t["bang"] not in names:
            continue
        cols = {c["cot"]: c for c in t["cots"]}
        for fk in t.get("fks") or []:
            if fk["bangCha"] not in names:
                continue
            col = fk["cotCon"]
            # UNIQUE lọc "cột IS NOT NULL" vẫn là 1-1; lọc theo điều kiện khác (vd. BAO_LUU còn hiệu lực) giữ 0..n
            one_one = any(i["uniq"] and i["cotIdx"] == col and i.get("loc") in (None, f"([{col}] IS NOT NULL)")
                          for i in t.get("idx") or [])
            out.append((fk["bangCha"], t["bang"], col, any(cols[c.strip()]["nullable"] for c in col.split(",")), one_one, fk["xoa"]))
    return out


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    meta = load_meta()
    kept = [t for t in meta if keep(t["bang"])]
    rels = relations(meta)
    fk_total = sum(1 for t in kept for fk in t.get("fks") or [] if keep(fk["bangCha"]))
    assert len(rels) == fk_total, (len(rels), fk_total)

    lines = ["```mermaid", "erDiagram"]
    for parent, child, col, nullable, one_one, _ in sorted(rels):
        left = "|o" if nullable else "||"
        right = "o|" if one_one else "o{"
        lines.append(f'  {parent} {left}--{right} {child} : "{col}"')
    for t in sorted(kept, key=lambda t: t["bang"]):
        lines.append(f"  {t['bang']} {{")
        for c in t["cots"]:
            keys = ",".join(k for k, on in (("PK", c["pk"]), ("FK", c["fk"])) if on)
            lines.append(f"    {c['kieu']} {c['cot']}{' ' + keys if keys else ''}")
        lines.append("  }")
    lines.append("```")

    rows = ["| # | Bảng cha (1) | Bảng con (nhiều) | Cột khóa ngoại | Bắt buộc | Bản số | Xóa cha |", "|---|---|---|---|---|---|---|"]
    for n, (parent, child, col, nullable, one_one, xoa) in enumerate(sorted(rels), 1):
        rows.append(f"| {n} | {parent} | {child} | {col} | {'không' if nullable else 'có'} | {'0..1' if nullable else '1'} – {'0..1' if one_one else '0..n'} | {xoa} |")

    tables = ["| Bảng | Số cột | Mô tả |", "|---|---|---|"]
    tables += [f"| {t['bang']} | {len(t['cots'])} | {TABLE_DESC.get(t['bang'], '')} |" for t in sorted(kept, key=lambda t: t["bang"])]

    linked = {r[0] for r in rels} | {r[1] for r in rels}
    alone = sorted(t["bang"] for t in kept if t["bang"] not in linked)
    skipped = sorted(t["bang"] for t in meta if not keep(t["bang"]))
    doc = [
        "# 08. ERD mẫu để vẽ lại bằng StarUML (bước 1.10)",
        "",
        "Sinh bằng `database/sinh_erd.py` từ metadata thật của `FitGymDev` (đọc qua `database/metadata.sql`). "
        "Đây là bản nháp: bố cục, nhóm bảng và ký hiệu do người vẽ điều chỉnh trong StarUML.",
        "",
        f"Phạm vi: {len(kept)} bảng ({len(kept) - 1} bảng nghiệp vụ + `AspNetUsers`), {len(rels)} quan hệ khóa ngoại. "
        f"Không vẽ {len(skipped)} bảng Identity phụ: {', '.join(skipped)} (đều chỉ trỏ về `AspNetUsers`/`AspNetRoles`, xóa CASCADE).",
        "",
        "Quy ước bản số: khóa ngoại NOT NULL thì phía cha là `||` (đúng 1), cho phép NULL thì `|o` (0..1). "
        "Khóa ngoại có UNIQUE trên đúng cột đó (không lọc, hoặc chỉ lọc `IS NOT NULL`) thì phía con là `o|` (0..1), còn lại `o{` (0..n).",
        "",
        "## 1. Sơ đồ (Mermaid)",
        "",
        "Xem trực tiếp trong VS Code (extension Markdown Preview Mermaid) hoặc dán vào https://mermaid.live.",
        "",
        *lines,
        "",
        "## 2. Danh sách quan hệ (dùng khi nối Relationship trong StarUML)",
        "",
        *rows,
        "",
        "## 3. Ghi chú cho người vẽ",
        "",
        f"- Bảng không có khóa ngoại nào (đứng riêng trên sơ đồ): {', '.join(alone) or 'không có'}.",
        "- `BAO_LUU` có hai khóa ngoại tới `NHAN_VIEN`: `MaNguoiTao` (NULL khi hội viên tự gửi, khi đó có `MaHoiVienYeuCau`) và `MaNguoiDuyet` (thêm ở migration "
        "`Week9Constraints` ngày 09/12/2026, NULL khi chưa duyệt).",
        "- `DANG_KY_GOI_TAP.MaDangKyGoc` là quan hệ tự tham chiếu (gia hạn trỏ về đăng ký gốc).",
        "- `THANH_TOAN` có hai khóa ngoại tùy chọn `MaDangKy`/`MaPhieuKho`; CHECK `CK_THANH_TOAN_Nguon` buộc đúng một trong hai khác NULL.",
        "",
        "## 4. Danh sách bảng",
        "",
        *tables,
        "",
    ]
    path = OUT / "08_ERD_mau.md"
    path.write_text("\n".join(doc), encoding="utf-8")
    print(path, len(kept), "bảng;", len(rels), "quan hệ")


if __name__ == "__main__":
    main()
