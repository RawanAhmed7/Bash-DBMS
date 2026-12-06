#!/usr/bin/bash
# Purpose: Connect To Database (opens the table menu)

connect_db() {
    local name real
    read -r -p "Database name: " name || return
    validate_name "$name" || return

    real=$(find_ci "$DB_ROOT" "$name")
    if [[ -z $real ]]; then
        echo "Database '$name' not found"
        return
    fi

    echo "Connected to '$real'"
    ( cd "$DB_ROOT/$real" && db_menu "$DB_ROOT/$real" )
}
