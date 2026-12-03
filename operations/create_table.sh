#!/usr/bin/bash
# Purpose: Create Table (ask name, columns, datatype, PK once)

create_table() {
    read -r -p "Table name: " t || return
    validate_name "$t" || return

    local meta=".${t}_metadata"
    if [[ -e $t || -e $meta ]]; then
        echo "Table '$t' already exists"
        return
    fi

    read -r -p "Number of columns: " n || return
    [[ $n =~ ^[1-9][0-9]*$ ]] || { echo "Invalid number"; return; }

    local PS3
    local i cname ctype pk a tmp pk_set=0 names=()
    tmp=$(mktemp)

    for (( i=1; i<=n; i++ )); do
        while true; do
            read -r -p "Column $i name: " cname || { rm -f "$tmp"; return; }
            validate_name "$cname" || continue
            [[ " ${names[*]} " == *" $cname "* ]] && { echo "Duplicate column"; continue; }
            break
        done
        names+=("$cname")

        PS3="Type of $cname> "
        ctype=""
        select ctype in int str; do
            [[ -n $ctype ]] && break
            echo "Invalid choice"
        done
        [[ -n $ctype ]] || { rm -f "$tmp"; return; }

        pk=""
        if (( !pk_set )); then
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

    if (( !pk_set )); then
        echo "A primary key is required. Table creation failed."
        rm -f "$tmp"
        return
    fi

    if mv "$tmp" "$meta" && touch "$t"; then
        echo "Table '$t' created"
    else
        echo "Failed to create table '$t'"
        rm -f "$tmp" "$meta" "$t"
    fi
}
