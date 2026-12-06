#!/usr/bin/bash
# Purpose: List Databases

list_dbs() {
    local found=0 d name
    for d in "$DB_ROOT"/*/; do
        [[ -d $d ]] || continue
        name=$(basename "$d")
        validate_name "$name" >/dev/null || continue
        echo "$name"
        found=1
    done
    (( found )) || echo "No databases yet"
}
