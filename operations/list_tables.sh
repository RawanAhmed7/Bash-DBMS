#! /usr/bin/bash

list_tables() {
    local f found=0
    for f in *; do
        [[ -f $f && -f ".${f}_metadata" ]] || continue
        echo "$f"
        found=1
    done
    (( found )) || echo "No tables"
}
