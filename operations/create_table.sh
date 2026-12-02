#!/usr/bin/bash

# Purpose: Create Table (ask name, columns, datatype, PK once)

create_table() {
    read -r -p "Table name: " t
    validate_name "$t" || { echo "Invalid name"; return; }

    local meta=".${t}_metadata"
    if [[ -e $t || -e $meta ]]; then
        echo "Table '$t' already exists"
        return
    fi

    read -r -p "Number of columns: " n
    [[ $n == +([0-9]) && $n -gt 0 ]] || { echo "Invalid number"; return; }

    local i cname ctype pk a tmp pk_set=0 names=() old_ps3=$PS3
    tmp=$(mktemp)

    for (( i=1; i<=n; i++ )); do
        while true; do
            read -r -p "Column $i name: " cname
            validate_name "$cname" || { echo "Invalid name"; continue; }
            [[ " ${names[*]} " == *" $cname "* ]] && { echo "Duplicate column"; continue; }
            break
        done
        names+=("$cname")

        PS3="Type of $cname> "
        select ctype in int str; do
            [[ -n $ctype ]] && break
            echo "Invalid choice"
        done
        PS3=$old_ps3

        pk=""
        if (( !pk_set )); then
            while true; do
                read -r -p "Make '$cname' the primary key? (y/n): " a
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
