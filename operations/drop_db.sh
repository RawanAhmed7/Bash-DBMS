#!/usr/bin/bash
# Purpose: Drop Database (with confirmation)

drop_db() {
    local name real c
    read -r -p "Database name: " name || return
    validate_name "$name" || return

    real=$(find_ci "$DB_ROOT" "$name")
    if [[ -z $real ]]; then
        echo "Database '$name' not found"
        return
    fi

    read -r -p "Delete database '$real' and all its tables? (y/n): " c || return
    if [[ $c == [yY] ]]; then
        if rm -r "$DB_ROOT/$real"; then
            echo "Database '$real' dropped"
        else
            echo "Failed to drop '$real'"
        fi
    else
        echo "Drop of '$real' cancelled"
    fi
}
