"""Sinh lược đồ quan hệ, khóa, phụ thuộc hàm và dạng chuẩn của các bảng nghiệp vụ từ metadata thật của FitGymDev.
Chạy: python database/sinh_chuan_hoa.py  ->  BaoCao/MinhChung_CuoiKy/03_luoc_do_va_chuan_hoa.md
Khóa và cột đọc từ CSDL. Phần NOTE do người phân tích ghi, vì phụ thuộc hàm phụ thuộc nghĩa nghiệp vụ.
"""
import sys

from sinh_tu_dien_du_lieu import AREAS, OUT, load_meta

# Bảng có điểm cần giải thích. Bảng không có ở đây: mọi thuộc tính không khóa chỉ phụ thuộc vào khóa, đạt 3NF.
NOTE = {
    "CA_LAM": ("3NF", "ChenhLech = TienMatThucDem − TienMatHeThong là cột tính của SQL Server, ứng dụng không ghi được nên không thể lệch. TienMatHeThong và QrHeThong là số chốt tại lúc đóng ca, giữ lại làm biên bản"),
    "DANG_KY_GOI_TAP": ("Chưa đạt 3NF, có chủ ý", "Khi có MaKhuyenMai thì MaKhuyenMai → MaGoiTap (mỗi khuyến mãi thuộc một gói). Vẫn giữ MaGoiTap vì phần lớn đăng ký không có khuyến mãi. RegistrationService chỉ áp khuyến mãi của đúng gói. GiaGoc, TongTien, NgayKetThuc là giá trị chốt lúc đăng ký, không suy lại từ bảng giá hiện tại"),
    "BUA_AN_GOI_Y": ("3NF, chưa đạt BCNF", "MaMonAn → LoaiBua, nhưng LoaiBua nằm trong khóa dự tuyển (MaHoiVien, Ngay, LoaiBua) nên không vi phạm 3NF. Cột này cần có để UNIQUE chặn hai món cho cùng một bữa"),
    "BAI_TAP": ("Ngoại lệ 1NF có chủ ý", "HuongDan lưu JSON (các bước, lỗi thường gặp, nguồn). Ứng dụng luôn đọc nguyên khối để hiển thị, không lọc hay cập nhật từng phần. Các cột còn lại đạt 3NF"),
    "HO_SO_TAP_LUYEN": ("3NF", "Trước 23/12/2026 có hai cột lưu danh sách cách nhau dấu phẩy (DungCu, NhomCoUuTien), vi phạm 1NF. Đã tách thành HO_SO_DUNG_CU và HO_SO_NHOM_CO_UU_TIEN"),
    "CHI_TIET_PHIEU_KHO": ("3NF", "DonGia là giá tại lúc lập phiếu, không phụ thuộc HANG_HOA.GiaBan hiện tại"),
    "NHAT_KY_THAO_TAC": ("3NF", "TenDangNhap là giá trị tại lúc thao tác. Không đặt khóa ngoại để nhật ký còn đọc được khi tài khoản bị xóa"),
    "KET_QUA_PHAN_TICH_AI": ("3NF", "CHECK buộc đúng một trong hai cột MaBuoiTap, MaHoiVien có giá trị, nên không có hai đường suy ra hội viên cho cùng một dòng"),
    "CHI_TIET_LAN_TAP_AI": ("3NF", "Dat là kết luận theo ngưỡng tại lúc phân tích. Ngưỡng trong DANH_MUC_LOI_AI có thể đổi sau đó, nên Dat không suy ra được từ các cột số đo"),
    "CHI_TIET_LOI_AI": ("3NF", "Từ luat-1.4 SoLanLoi của lỗi tính theo từng lần đếm lại được từ LOI_TUNG_LAN_AI. Vẫn giữ vì bản ghi cũ chỉ có tổng và SQ-FATIGUE tính cho cả hiệp. API kiểm hai nơi khớp nhau trước khi lưu, truy_van_kiem_chung.sql kiểm lại"),
    "THANH_TOAN": ("3NF", "CHECK buộc đúng một trong hai cột MaDangKy, MaPhieuKho có giá trị"),
    "THONG_BAO_DA_DOC": ("3NF", "MaThongBao ghép loại và mã đối tượng (ví dụ payment-12). Thông báo không lưu thành bảng mà tính từ dữ liệu gốc, nên cột này chỉ dùng để so khớp nguyên giá trị"),
}


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    meta = {t["bang"]: t for t in load_meta()}
    assert set(NOTE) <= set(meta), set(NOTE) - set(meta)
    lines = ["# Lược đồ quan hệ, phụ thuộc hàm và dạng chuẩn", "",
             "Đọc từ `FitGymDev` bằng `database/sinh_chuan_hoa.py`. Khóa chính in đậm, khóa ngoại in nghiêng. "
             "Khóa dự tuyển lấy từ chỉ mục UNIQUE không có điều kiện lọc.", ""]
    total = {}
    for area, tables in AREAS.items():
        lines += [f"## {area}", "", "| Lược đồ quan hệ | Khóa dự tuyển khác | Phụ thuộc hàm chính | Dạng chuẩn | Ghi chú |", "|---|---|---|---|---|"]
        for name in tables:
            t = meta[name]
            pk = [c["cot"] for c in t["cots"] if c["pk"]]
            rest = [c["cot"] for c in t["cots"] if not c["pk"]]
            cols = ", ".join(f"**{c['cot']}**" if c["pk"] else f"*{c['cot']}*" if c.get("fk") else c["cot"] for c in t["cots"])
            keys = [i["cotIdx"].replace(",", ", ") for i in t.get("idx") or [] if i["uniq"] and not i["pk"] and not i.get("loc")]
            nf, note = NOTE.get(name, ("3NF", ""))
            total[nf] = total.get(nf, 0) + 1
            fd = f"{', '.join(pk)} → {', '.join(rest)}" if rest else "Không có thuộc tính ngoài khóa"
            lines.append(f"| {name}({cols}) | {'; '.join(f'({k})' for k in keys) or '–'} | {fd} | {nf} | {note} |")
        lines.append("")
    lines += ["## Tổng hợp", "", "| Dạng chuẩn | Số bảng |", "|---|---|"] + [f"| {k} | {v} |" for k, v in sorted(total.items(), key=lambda x: -x[1])] + [f"| Tổng | {sum(total.values())} |", ""]
    (OUT / "03_luoc_do_va_chuan_hoa.md").write_text("\n".join(lines), encoding="utf-8")
    print(total, sum(total.values()))


if __name__ == "__main__":
    main()
