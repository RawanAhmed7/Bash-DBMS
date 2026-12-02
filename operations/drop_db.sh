
#!/usr/bin/bash

drop_db() {
    read -r -p "Database name: " name
    if ! validate_name "$name" || [[ ! -d "$DB_ROOT/$name" ]]; then
        echo "Database '$name' not found"
        return
    fi

    read -r -p "Delete database '$name' and all its tables? (y/n): " c
    if [[ $c == [yY] ]]; 
   then
        if rm -r "$DB_ROOT/$name"; then
            echo "Database '$name' dropped"
        else
            echo "Failed to drop '$name'"
        fi
    else
        echo "Drop of '$name' cancelled"
    fi
}
