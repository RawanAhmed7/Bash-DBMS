#!/usr/bin/bash
# Purpose: Create Table (name, columns, datatype, optional primary key)

create_table() {
    local t meta existing n i cname ctype pk a tmp pk_set=0
    local PS3

    read -r -p "Table name: " t || return
    validate_name "$t" || return
    meta=".${t}_metadata"

    existing=$(find_ci . "$t")
    if [[ -n $existing || -e $meta ]]; then
        echo "Table '${existing:-$t}' already exists"
        return
    fi

    read -r -p "Number of columns: " n || return
    [[ $n =~ ^[1-9][0-9]*$ ]] || { echo "Invalid number"; return; }

    tmp=$(mktemp)                     
    for (( i=1; i<=n; i++ )); do

        while true; do
            read -r -p "Column $i name: " cname || { rm -f "$tmp"; return; }
            validate_name "$cname" || continue
            if [[ -n $(col_index "$tmp" "$cname") ]]; then
                echo "Duplicate column"
                continue
            fi
            break
        done

        PS3="Type of $cname> "
        ctype=""
        select ctype in int float str; do
            [[ -n $ctype ]] && break
            echo "Invalid choice"
        done
        [[ -n $ctype ]] || { rm -f "$tmp"; return; }

        pk=""
        if [[ $pk_set -eq 0 ]]; then
            while true; do
                read -r -p "Make '$cname' the primary key? (y/n): " a || { rm -f "$tmp"; return; }
                case $a in
                    [yY]) pk="PK"; pk_set=1; break ;;
                    [nN]) break ;;
                    *)    echo "Please answer y or n" ;;
                esac
            done
        fi
        echo "$cname:$ctype:$pk" >> "$tmp"
    done

    mv "$tmp" "$meta"
    touch "$t"
    echo "Table '$t' created"
    if [[ $pk_set -eq 0 ]]; then
        echo "Note: the table has no primary key (duplicate rows are allowed)"
    fi
}
