#!/usr/bin/bash
# Purpose: Drop Table (data + metadata, with confirmation)

drop_table() {
    local name real ans
    read -r -p "Table name: " name || return
    validate_name "$name" || return

    real=$(find_ci . "$name")
    if [[ -z $real ]]; then
        echo "Table '$name' not found"
        return
    fi

    read -r -p "Are you sure you want to drop '$real' (y/n)? " ans || return
    if [[ $ans == [Yy] ]]; then
        rm -f "$real" ".${real}_metadata"
        echo "Table '$real' dropped"
    else
        echo "Cancelled"
    fi
}
