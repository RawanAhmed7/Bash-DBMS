#!/usr/bin/bash
# Purpose: Create Database (a directory under databases/)

create_db() {
    local name existing
    read -r -p "Database name: " name || return
    validate_name "$name" || return

    existing=$(find_ci "$DB_ROOT" "$name")
    if [[ -n $existing ]]; then
        echo "Database '$existing' already exists"
        return
    fi

    mkdir "$DB_ROOT/$name" && echo "Database '$name' created"
}
