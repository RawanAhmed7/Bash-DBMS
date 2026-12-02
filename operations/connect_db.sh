#! /usr/bin/bash


connect_db() {
    read -p "Database name: " name
    if validate_name "$name" && [[ -d "$DB_ROOT/$name" ]]; then
        ( cd "$DB_ROOT/$name" && db_menu "$DB_ROOT/$name" )
    else
        echo "Database '$name' not found"
    fi
}
