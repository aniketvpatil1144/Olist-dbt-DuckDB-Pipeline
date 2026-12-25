"""Download the raw Olist CSVs into data/raw.

The two zip files are hosted in my SQL case study repository
(github.com/aniketvpatil1144/Olist-Ecommerce-SQL-Case-Study) so the data is not stored twice.
Each download is checked against a SHA-256 hash before it is unpacked.

Usage:  python scripts/get_data.py
"""
import hashlib
import io
import pathlib
import urllib.request
import zipfile

BASE = "https://raw.githubusercontent.com/aniketvpatil1144/Olist-Ecommerce-SQL-Case-Study/main/data/"
FILES = {
    "olist_data_part1_orders_customers.zip": "e2b49d8b84a9e7de24c82d8f4ec0eca59a69c17627509a45eaabe3a406cf96fd",
    "olist_data_part2_items_products_reviews.zip": "df298bf73b4d9f28f555fd4552248c655deee4c99708901ba5a39b9a1037cc97",
}
EXPECTED_CSVS = 8
RAW = pathlib.Path(__file__).resolve().parent.parent / "data" / "raw"


def main() -> None:
    RAW.mkdir(parents=True, exist_ok=True)
    if len(list(RAW.glob("*.csv"))) == EXPECTED_CSVS:
        print(f"data/raw already has {EXPECTED_CSVS} CSV files, nothing to do.")
        return
    for name, expected_hash in FILES.items():
        print(f"Downloading {name} ...")
        with urllib.request.urlopen(BASE + name, timeout=120) as response:
            payload = response.read()
        actual_hash = hashlib.sha256(payload).hexdigest()
        if actual_hash != expected_hash:
            raise SystemExit(f"Checksum mismatch for {name}: got {actual_hash}")
        with zipfile.ZipFile(io.BytesIO(payload)) as archive:
            archive.extractall(RAW)
            print(f"  unpacked {len(archive.namelist())} files")
    print(f"Done: {len(list(RAW.glob('*.csv')))} CSV files in {RAW}")


if __name__ == "__main__":
    main()
