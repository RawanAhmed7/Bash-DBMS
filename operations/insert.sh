#!/usr/bin/bash
# Purpose: Insert a row (check datatype + PK uniqueness)

insert_into_table() {
    read -r -p "Table name: " t || return
    validate_name "$t" || return

    local meta=".${t}_metadata"
    [[ -f $t && -f $meta ]] || { echo "Table '$t' not found"; return; }

    local i v n ty pk names=() types=() pks=() values=()
    while IFS=: read -r n ty pk; do
        names+=("$n"); types+=("$ty"); pks+=("$pk")
    done < "$meta"

    for i in "${!names[@]}"; do
        while true; do
            read -r -p "${names[i]} (${types[i]}): " v || return
            validate_type "$v" "${types[i]}" || { echo "Invalid ${types[i]} value"; continue; }
            if [[ ${pks[i]} == PK ]] && pk_exists "$t" $((i+1)) "$v"; then
                echo "Primary key already exists"; continue
            fi
            break
        done
        values+=("$v")
    done

    ( IFS=:; echo "${values[*]}" ) >> "$t"
    echo "Row inserted into '$t'"
}
