#!/usr/bin/bash
# Purpose: Insert a row (datatype check, PK uniqueness, Enter / null = NULL)

insert_into_table() {
    local tb meta
    read -r -p "Table name: " tb || return
    resolve_table "$tb" || return
    tb=$TABLE
    meta=".${tb}_metadata"

    local names=() types=() pks=() n ty pk
    while IFS=: read -r n ty pk; do
        names+=("$n")
        types+=("$ty")
        pks+=("$pk")
    done < "$meta"

    local row="" i v
    for i in "${!names[@]}"; do
        while true; do
            if [[ ${pks[i]} == "PK" ]]; then
                read -r -p "${names[i]} (${types[i]}, PK): " v || return
                if is_null_input "$v"; then
                    echo "Primary key cannot be NULL"
                    continue
                fi
                if ! validate_type "$v" "${types[i]}"; then
                    echo "Invalid ${types[i]} value"
                    continue
                fi
                if pk_exists "$tb" $((i + 1)) "$v"; then
                    echo "Primary key already exists"
                    continue
                fi
            else
                read -r -p "${names[i]} (${types[i]}, Enter = NULL): " v || return
                if is_null_input "$v"; then
                    v=""                      # NULL is stored as an empty field
                elif ! validate_type "$v" "${types[i]}"; then
                    echo "Invalid ${types[i]} value"
                    continue
                fi
            fi
            break
        done

        if [[ $i -eq 0 ]]; then
            row=$v
        else
            row="$row:$v"
        fi
    done

    if [[ -z $(echo "$row" | tr -d ':') ]]; then
        echo "A row cannot have all values NULL"
        return
    fi

    echo "$row" >> "$tb"
    echo "Row inserted into '$tb'"
}
