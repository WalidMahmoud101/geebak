#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."
dir="$(mktemp -d)"
trap 'rm -rf "$dir"' EXIT
swiftc ios/Geebak/{Ledger,Capture,Exports}.swift ios/Tests/Regression.swift -o "$dir/check"
"$dir/check" > "$dir/paths"
python3 - "$dir/paths" <<'PY'
import sys,csv,zipfile,xml.etree.ElementTree as ET
xlsx,table=open(sys.argv[1]).read().splitlines()
with zipfile.ZipFile(xlsx) as z:
 assert z.testzip() is None
 for name in z.namelist(): ET.fromstring(z.read(name))
 sheet=z.read("xl/worksheets/sheet1.xml").decode()
 assert 'سكر &amp; شاي' in sheet and '<v>12.57</v>' in sheet
with open(table,encoding='utf-8-sig') as f:
 assert list(csv.reader(f))[2]==["'=1+1","12.57"]
print("Ledger, imports, Android tables, stock, invoice, CSV and workbook checks passed.")
PY
