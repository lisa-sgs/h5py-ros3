
#!/bin/sh
# Rename h5py -> h5py_s3 and integrate PEP 561 typing files.
# Usage: scripts/rename_module.sh <h5py-sdist-directory> <stubs-directory>

set -eu

if [ "$#" -ne 2 ]; then
    echo "Usage: $0 <h5py-sdist-directory> <stubs-directory>" >&2
    exit 1
fi

SDIST_DIR="$(cd "$1" && pwd)"
STUBS_DIR="$(cd "$2" && pwd)"

OLD=h5py
NEW=h5py_s3
BAK=.rename-bak

if [ ! -d "$STUBS_DIR" ]; then
    echo "ERROR: stubs directory not found: $STUBS_DIR" >&2
    exit 1
fi

if ! find "$STUBS_DIR" -type f -name '*.pyi' | grep -q .; then
    echo "ERROR: no .pyi files found in $STUBS_DIR" >&2
    exit 1
fi

cd "$SDIST_DIR"

# 1. Rename the package directory.
mv "$OLD" "$NEW"

# 2. Rename package references in build files.
sed -i"$BAK" -E "s/(['\"])${OLD}(['\"./])/\1${NEW}\2/g" \
    setup.py setup_build.py api_gen.py pyproject.toml

# 3. Copy the typing files into the renamed package.
cp -R "$STUBS_DIR"/. "$NEW"/
touch "$NEW/py.typed"

# 4. Adapt absolute imports in Python source and stubs.
find "$NEW" -type f \( \
    -name '*.py' -o \
    -name '*.pyx' -o \
    -name '*.pxd' -o \
    -name '*.pxi' -o \
    -name '*.pyi' \
\) -exec sed -i"$BAK" -E \
    -e "s/^([[:space:]]*)import ${OLD}(\.[A-Za-z0-9_.]+)? as /\1import ${NEW}\2 as /" \
    -e "s/^([[:space:]]*)import ${OLD}(\.[A-Za-z0-9_.]+)?[[:space:]]*$/\1import ${NEW}\2 as ${OLD}/" \
    -e "s/^([[:space:]]*)from ${OLD}([. ])/\1from ${NEW}\2/" \
    {} +

# 5. Declare every .pyi and py.typed file as setuptools package data.
# h5py 3.16.0 has include-package-data = false, so explicit declaration
# is required for these files to appear in the wheel.
if grep -q '^\[tool\.setuptools\.package-data\]' pyproject.toml; then
    echo "ERROR: package-data section already exists" >&2
    exit 1
fi

python - "$NEW" <<'PY'
import json
import sys
from pathlib import Path

package = Path(sys.argv[1])

files = sorted(
    path.relative_to(package).as_posix()
    for path in package.rglob("*")
    if path.is_file()
    and (path.suffix == ".pyi" or path.name == "py.typed")
)

if not files:
    raise SystemExit("ERROR: no typing files found in package")

with open("pyproject.toml", "a", encoding="utf-8") as f:
    f.write("\n[tool.setuptools.package-data]\n")
    f.write("h5py_s3 = " + json.dumps(files) + "\n")

print("Registered typing files:")
for name in files:
    print("  ", name)
PY

# 6. Remove sed backup files.
find . -name "*$BAK" -type f -delete

# 7. Safety checks.
if [ ! -f "$NEW/py.typed" ]; then
    echo "ERROR: py.typed missing" >&2
    exit 1
fi

if ! find "$NEW" -type f -name '*.pyi' | grep -q .; then
    echo "ERROR: no stubs installed in package" >&2
    exit 1
fi

if grep -rnE "^[[:space:]]*(import|from) ${OLD}([. ]|$)" "$NEW" \
    | grep -v "import ${NEW} as ${OLD}"; then
    echo "ERROR: remaining absolute '${OLD}' imports" >&2
    exit 1
fi

echo "OK: module renamed and typing integrated into ${NEW}"
