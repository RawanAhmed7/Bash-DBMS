#!/usr/bin/bash
# Purpose: Drop Table (data + metadata, with confirmation)

drop_table() {
    read -p "Table name: " tb
    validate_name "$tb" || return

    if [[ ! -f $tb ]]; then
        echo "Table not found"
        return
    fi

    read -p "Are you sure you want to drop $tb (y/n)? " ans
    if [[ $ans == [Yy] ]]; then
        rm "$tb" ".${tb}_metadata"
        echo "Table dropped"
    else
        echo "Cancelled"
    fi
}
