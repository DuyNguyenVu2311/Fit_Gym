"""Sinh ERD dạng StarUML (.mdj) từ metadata thật của FitGymDev: mỗi nhóm nghiệp vụ một sơ đồ.
Chạy: python database/sinh_erd_staruml.py  ->  BaoCao/SoDo_CuoiKy/ERD_nhap.mdj
Đây là bản nháp: tên bảng, cột, khóa, bản số đúng theo CSDL; vị trí do người vẽ sắp lại trong StarUML.
Bảng của nhóm khác chỉ hiện tên (ẩn cột) để đường nối không bị đứt.
"""
import itertools
import json
import sys

from sinh_erd import relations
from sinh_tu_dien_du_lieu import AREAS, ROOT, load_meta, sql_type

_n = itertools.count(1)
SPLIT = {"F. Tập luyện và nghỉ ngơi": {
    "F1. Hồ sơ và kế hoạch tập": ["HO_SO_TAP_LUYEN", "HO_SO_DUNG_CU", "HO_SO_NHOM_CO_UU_TIEN", "MUC_TIEU_TAP", "BAI_TAP", "MAU_LICH_TAP", "MAU_BUOI_TAP", "MAU_BAI_TAP", "KE_HOACH_TAP_LUYEN", "CHI_TIET_KE_HOACH"],
    "F2. Buổi tập và theo dõi": ["BUOI_TAP", "CHI_TIET_BUOI_TAP", "BAI_THEM_BUOI_TAP", "CHI_SO_CO_THE", "CHECKIN_NGHI_NGOI", "CHECKIN_DAU_CO", "THAM_SO_HE_THONG", "CAI_DAT_HOI_VIEN", "THONG_BAO_DA_DOC"]}}
ROW, PAD, GAPX, GAPY = 15, 28, 170, 45


def new(kind, parent, **kw):
    return {"_type": kind, "_id": f"FG{next(_n):010d}", **({"_parent": ref(parent)} if parent else {}), **kw}


def ref(o):
    return {"$ref": o["_id"]}


def layers(names, rels):
    """Cột trái là bảng cha, bảng con nằm bên phải bảng cha xa nhất."""
    level = {n: 0 for n in names}
    for _ in names:
        for parent, child, *_ in rels:
            if parent in level and child in level and parent != child:
                level[child] = max(level[child], level[parent] + 1)
    cols = {}
    for n in names:
        cols.setdefault(level[n], []).append(n)
    return [cols[k] for k in sorted(cols)]


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    meta = {t["bang"]: t for t in load_meta()}
    rels = [r for r in relations(list(meta.values()))]
    project = new("Project", None, name="Fit_Gym ERD", ownedElements=[])
    model = new("ERDDataModel", project, name="ERD Fit_Gym", ownedElements=[])
    project["ownedElements"].append(model)

    entity, columns = {}, {}
    for name in sorted({x for r in rels for x in r[:2]} | {t for ts in AREAS.values() for t in ts}):
        e = new("ERDEntity", model, name=name, ownedElements=[], columns=[])
        for c in meta[name]["cots"]:
            if name == "AspNetUsers" and c["cot"] not in ("Id", "UserName", "PasswordHash", "MaPinHash", "TrangThai", "PhaiDoiMatKhau"):
                continue
            col = new("ERDColumn", e, name=c["cot"], type=sql_type(c), length="", primaryKey=bool(c["pk"]), foreignKey=bool(c.get("fk")), nullable=bool(c["nullable"]))
            e["columns"].append(col)
        entity[name] = e
        model["ownedElements"].append(e)
    relation = []
    for parent, child, col, nullable, one_one, _ in rels:
        r = new("ERDRelationship", entity[parent], name="", documentation=f"Khóa ngoại {child}.{col}", identifying=False)
        r["end1"] = new("ERDRelationshipEnd", r, reference=ref(entity[parent]), cardinality="0..1" if nullable else "1")
        r["end2"] = new("ERDRelationshipEnd", r, reference=ref(entity[child]), cardinality="0..1" if one_one else "0..*")
        entity[parent]["ownedElements"].append(r)
        relation.append((parent, child, r))

    diagrams = {}
    for area, tables in AREAS.items():
        diagrams.update(SPLIT.get(area, {area: tables}))
    for area, tables in diagrams.items():
        dg = new("ERDDiagram", model, name=area, ownedViews=[])
        model["ownedElements"].append(dg)
        inside = [r for r in relation if r[1] in tables]
        names = list(dict.fromkeys([p for p, _, _ in inside if p not in tables] + tables))
        cols_of = layers(names, inside)
        level = {n: i for i, col in enumerate(cols_of) for n in col}
        # Đường nối qua hơn một cột đi vòng phía trên các bảng, mỗi đường một làn.
        far = [r for r in inside if level[r[1]] - level[r[0]] > 1]
        top = 30 + 12 * len(far)
        view, x = {}, 40
        for col in cols_of:
            y, widest = top + 10, 0
            for n in col:
                full = n in tables
                cols = entity[n]["columns"] if full else []
                lines = [f"{c['name']}: {c['type']}" for c in cols]
                w = max([len(n) * 9 + 20] + [len(t) * 7 + 50 for t in lines])
                h = PAD + ROW * len(cols) + (8 if cols else 0)
                v = new("ERDEntityView", dg, model=ref(entity[n]), subViews=[], font="Arial;13;0", left=x, top=y, width=w, height=h, suppressColumns=not full)
                label = new("LabelView", v, font="Arial;13;1", left=x, top=y + 5, width=w, height=13, text=n)
                box = new("ERDColumnCompartmentView", v, model=ref(entity[n]), subViews=[], font="Arial;13;0", left=x, top=y + 23, width=w, height=max(h - 23, 10), visible=full)
                for i, c in enumerate(cols):
                    box["subViews"].append(new("ERDColumnView", box, model=ref(c), font="Arial;13;0", left=x + 5, top=y + 28 + ROW * i, width=w - 10, height=13))
                v["subViews"] = [label, box]
                v["nameLabel"], v["columnCompartment"] = ref(label), ref(box)
                dg["ownedViews"].append(v)
                view[n] = v
                y += h + GAPY
                widest = max(widest, w)
            x += widest + GAPX
        edges_at = {}
        lane = {}
        for parent, child, r in inside:
            a, b = view[parent], view[child]

            def port(v, side):
                """Mỗi đường nối vào bảng ở một độ cao riêng."""
                key = (v["_id"], side)
                edges_at[key] = edges_at.get(key, 0) + 1
                return v["top"] + 12 + (14 * edges_at[key]) % max(v["height"] - 14, 15)

            def track(col, before):
                """Mỗi đường dọc trong khe giữa hai cột có một làn riêng."""
                key = (col, before)
                lane[key] = lane.get(key, 0) + 1
                return lane[key] * 9

            right = a["left"] + a["width"]
            if parent == child:
                points = f"{right - 1}:{a['top'] + a['height'] - 60};{right + 30}:{a['top'] + a['height'] - 60};{right + 30}:{a['top'] + a['height'] - 20};{right - 1}:{a['top'] + a['height'] - 20}"
            else:
                ay, by = port(a, "r"), port(b, "l")
                x2 = b["left"] - 30 - track(level[child], True)
                if (parent, child, r) in far:
                    x1 = right + 30 + track(level[parent], False)
                    ytop = 20 + 12 * far.index((parent, child, r))
                    points = f"{right - 1}:{ay};{x1}:{ay};{x1}:{ytop};{x2}:{ytop};{x2}:{by};{b['left']}:{by}"
                else:
                    points = f"{right - 1}:{ay};{x2}:{ay};{x2}:{by};{b['left']}:{by}"
            ev = new("ERDRelationshipView", dg, model=ref(r), subViews=[], font="Arial;13;0", head=ref(b), tail=ref(a), lineStyle=0, points=points)
            for key, pos, vis in (("nameLabel", 1, False), ("tailNameLabel", 2, True), ("headNameLabel", 0, True)):
                lab = new("EdgeLabelView", ev, font="Arial;13;0", visible=vis, height=13, alpha=1.57 if pos == 1 else 0.52, distance=15 if pos == 1 else 30, hostEdge=ref(ev), edgePosition=pos)
                ev["subViews"].append(lab)
                ev[key] = ref(lab)
            dg["ownedViews"].append(ev)
    drawn = sorted(t for ts in diagrams.values() for t in ts)
    assert drawn == sorted(t for t in meta if not t.startswith("AspNet")), "mỗi bảng nghiệp vụ phải nằm trong đúng một sơ đồ"
    out = ROOT / "BaoCao" / "SoDo_CuoiKy"
    out.mkdir(parents=True, exist_ok=True)
    (out / "ERD_nhap.mdj").write_text(json.dumps(project, ensure_ascii=False, indent=1), encoding="utf-8")
    print(len(drawn), "bảng;", len(diagrams), "sơ đồ;", len(relation), "quan hệ")


if __name__ == "__main__":
    main()
