#! /usr/bin/bash 

list_dbs() {
    local found=0
    for d in "$DB_ROOT"/*/; 
    do
        [[ -d $d ]] || continue
        basename "$d"; found=1
    done
    (( found )) || echo "No databases yet"
}
