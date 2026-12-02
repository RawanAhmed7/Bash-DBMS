create_db() {
    read -p "Database name: " name
    if ! validate_name "$name"; then

        return
    fi
    if [[ -d "$DB_ROOT/$name" ]]; then
        echo "Database '$name' already exists"
        return
    fi
    mkdir "$DB_ROOT/$name" && echo "Database '$name' created"
}
