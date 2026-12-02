#! /usr/bin/bash 

list_tables() {
    local found=0
    for f in *; do
        [[ -f $f ]] && { echo "$f"; found=1; }
    done
    (( found )) || echo "No tables"
}
