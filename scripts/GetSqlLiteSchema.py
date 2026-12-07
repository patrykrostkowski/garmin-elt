# Language: Python 3.9+ (stdlib only)
# Usage: python GetSqlLiteSchema.py [optional_path_to_DBs_dir]
import csv
import sqlite3
import sys
from pathlib import Path

DB_DIR = Path(sys.argv[1]) if len(sys.argv) > 1 else Path.home() / "HealthData" / "DBs"
OUT_CSV = Path("sqlite_schema_dump.csv")


def q_ident(name: str) -> str:
    return '"' + name.replace('"', '""') + '"'


def fmt_sample(val) -> str:
    if val is None:
        return ""
    if isinstance(val, (bytes, bytearray)):
        return f"<BLOB {len(val)}B>"
    return str(val).replace("\r", " ").replace("\n", " ")[:60]


def dump_databases(db_dir: Path, out_csv: Path) -> None:
    db_files = sorted(db_dir.glob("*.db"))
    if not db_files:
        raise FileNotFoundError(f"No .db files found in: {db_dir}")

    fieldnames = [
        "db_file",
        "table_name",
        "row_count",
        "col_id",
        "column_name",
        "sqlite_type",
        "not_null",
        "pk_ordinal",
        "non_null_count",
        "min_sample",
        "max_sample",
    ]

    rows_out = []

    for db_path in db_files:
        uri = f"{db_path.resolve().as_uri()}?mode=ro"
        try:
            con = sqlite3.connect(uri, uri=True)
        except sqlite3.Error as exc:
            print(f"[ERROR] {db_path.name}: {exc}")
            continue

        with con:
            cur = con.cursor()
            tables = [
                r[0]
                for r in cur.execute(
                    """
                    SELECT name
                    FROM sqlite_master
                    WHERE type = 'table'
                      AND name NOT LIKE 'sqlite_%'
                    ORDER BY name
                    """
                ).fetchall()
            ]

            for table_name in tables:
                try:
                    cols = cur.execute(f"PRAGMA table_info({q_ident(table_name)})").fetchall()
                except sqlite3.Error as exc:
                    print(f"[WARN] {db_path.name}.{table_name} table_info skipped: {exc}")
                    continue

                if not cols:
                    continue

                row_count = ""
                stats = {}

                agg_exprs = ["COUNT(*)"]
                for _, col_name, *_ in cols:
                    qc = q_ident(col_name)
                    agg_exprs.append(f"COUNT({qc})")
                    agg_exprs.append(f"MIN({qc})")
                    agg_exprs.append(f"MAX({qc})")

                try:
                    res = cur.execute(
                        f"SELECT {', '.join(agg_exprs)} FROM {q_ident(table_name)}"
                    ).fetchone()
                    row_count = res[0]
                    for i, (_, col_name, *_) in enumerate(cols):
                        base = 1 + i * 3
                        stats[col_name] = (res[base], res[base + 1], res[base + 2])
                except sqlite3.Error as exc:
                    print(f"[WARN] {db_path.name}.{table_name} stats skipped: {exc}")

                for cid, col_name, col_type, notnull, _dflt, pk in cols:
                    nn_cnt, min_v, max_v = stats.get(col_name, ("", None, None))
                    rows_out.append(
                        {
                            "db_file": db_path.name,
                            "table_name": table_name,
                            "row_count": row_count,
                            "col_id": cid + 1,
                            "column_name": col_name,
                            "sqlite_type": col_type or "",
                            "not_null": notnull,
                            "pk_ordinal": pk,
                            "non_null_count": nn_cnt,
                            "min_sample": fmt_sample(min_v),
                            "max_sample": fmt_sample(max_v),
                        }
                    )

            print(f"[OK] {db_path.name}: {len(tables)} tables")

    with out_csv.open("w", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(f, fieldnames=fieldnames)
        writer.writeheader()
        writer.writerows(rows_out)

    print(f"\nSaved {len(rows_out)} column definitions to {out_csv.resolve()}")


if __name__ == "__main__":
    dump_databases(DB_DIR, OUT_CSV)