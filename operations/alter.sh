#!/usr/bin/bash
# Purpose: Alter Table (add column(s), drop column(s), rename table, rename database)

alter_show_columns() {
    echo "Columns of '$1':"
    awk -F: '{printf "  %d) %s (%s)%s\n", NR, $1, $2, ($3=="PK" ? " PK" : "")}' ".${1}_metadata"
}

alter_add_column() {
    local tb=$1 meta=".${1}_metadata"
    local PS3 cname ctype dflt rows

    while true; do
        read -r -p "New column name: " cname || return 1
        validate_name "$cname" || continue
        if [[ -n $(col_index "$meta" "$cname") ]]; then
            echo "Column '$cname' already exists"
            continue
        fi
        break
    done

    PS3="Type of $cname> "
    ctype=""
    select ctype in int str; do
        [[ -n $ctype ]] && break
        echo "Invalid choice"
    done
    [[ -n $ctype ]] || return 1

    rows=$(grep -c . "$tb")
    dflt=""
    if (( rows > 0 )); then
        while true; do
            read -r -p "Value for the $rows existing row(s) ($ctype) [Enter = NULL]: " dflt || return 1
            if is_null_input "$dflt"; then
                dflt=""
                break
            fi
            validate_type "$dflt" "$ctype" && break
            echo "Invalid $ctype value"
        done
    fi

    { awk '1' "$meta"; echo "$cname:$ctype:"; } > "$meta.tmp"
    DFLT="$dflt" awk -F: -v OFS=: 'NF{print $0 OFS ENVIRON["DFLT"]; next} {print}' "$tb" > "$tb.tmp"

    if mv "$tb.tmp" "$tb" && mv "$meta.tmp" "$meta"; then
        echo "Column '$cname' ($ctype) added"
    else
        rm -f "$tb.tmp" "$meta.tmp"
        echo "Failed to add column '$cname'"
        return 1
    fi
}

alter_drop_columns() {
    local tb=$1 meta=".${1}_metadata"
    local input name num pk delstr="," remaining ans
    local -a cols

    read -r -p "Columns to drop (comma separated, e.g. name,age): " input || return 1
    [[ -n $input ]] || { echo "No columns entered"; return 1; }
    IFS=',' read -ra cols <<< "$input"

    for name in "${cols[@]}"; do
        name=$(trim "$name")

        [[ -n $name ]] || { echo "Empty column name in the list"; return 1; }

        num=$(col_index "$meta" "$name")
        [[ -n $num ]] || { echo "Column '$name' not found"; return 1; }

        pk=$(awk -F: -v n="$num" 'NR==n{print $3}' "$meta")
        [[ $pk == PK ]] && { echo "Cannot drop the primary key column '$name'"; return 1; }

        [[ $delstr == *",$num,"* ]] && { echo "Column '$name' is listed twice"; return 1; }
        delstr+="$num,"
    done

    remaining=$(awk -F: -v del="$delstr" 'index(del, "," NR ",")==0' "$meta" | wc -l)
    (( remaining > 0 )) || { echo "A table must keep at least one column"; return 1; }

    read -r -p "Drop ${#cols[@]} column(s) and all their data (y/n)? " ans || return 1
    [[ $ans == [Yy] ]] || { echo "Cancelled"; return 1; }

    awk -F: -v del="$delstr" 'index(del, "," NR ",")==0' "$meta" > "$meta.tmp"
    awk -F: -v del="$delstr" '
        NF {
            out = ""; first = 1
            for (i = 1; i <= NF; i++)
                if (index(del, "," i ",") == 0) { out = out (first ? "" : ":") $i; first = 0 }
            print out; next
        }
        { print }' "$tb" > "$tb.tmp"

    if grep -qE '^:*$' "$tb.tmp"; then
        rm -f "$tb.tmp" "$meta.tmp"
        echo "Cannot drop: some rows would have all values NULL"
        return 1
    fi

    if mv "$tb.tmp" "$tb" && mv "$meta.tmp" "$meta"; then
        echo "Column(s) dropped"
    else
        rm -f "$tb.tmp" "$meta.tmp"
        echo "Failed to drop columns"
        return 1
    fi
}

alter_rename_table() {
    local old=$1 new existing
    read -r -p "New table name: " new || return 1
    validate_name "$new" || return 1
    [[ $new == "$old" ]] && { echo "The new name is the same as the old name"; return 1; }

    existing=$(find_ci . "$new")
    if [[ -n $existing && $existing != "$old" ]] || [[ -e ".${new}_metadata" ]]; then
        echo "Table '${existing:-$new}' already exists"
        return 1
    fi

    mv -- "$old" "$new" || { echo "Rename failed"; return 1; }
    if ! mv -- ".${old}_metadata" ".${new}_metadata"; then
        mv -- "$new" "$old"
        echo "Rename failed"
        return 1
    fi
    ALTER_NEWNAME=$new
    echo "Table '$old' renamed to '$new'"
}

alter_rename_database() {
    local old parent new existing
    old=$(basename "$PWD")
    parent=$(dirname "$PWD")

    read -r -p "New database name: " new || return 1
    validate_name "$new" || return 1
    [[ $new == "$old" ]] && { echo "The new name is the same as the old name"; return 1; }

    existing=$(find_ci "$parent" "$new")
    if [[ -n $existing && $existing != "$old" ]]; then
        echo "Database '$existing' already exists"
        return 1
    fi

    cd "$parent" || return 1
    if ! mv -- "$old" "$new"; then
        cd "$old" || return 1
        echo "Rename failed"
        return 1
    fi
    cd "$new" || return 1
    ALTER_NEWDB=$new
    echo "Database '$old' renamed to '$new'"
}

alter_table() {
    local tb
    read -r -p "Table name: " tb || return
    resolve_table "$tb" || return
    tb=$TABLE

    local PS3="Alter> " choice a
    select choice in "Add column(s)" "Drop column(s)" "Rename table" "Show columns" "Rename database" "Back"
    do
        case $choice in
            "Add column(s)")
                while true; do
                    alter_add_column "$tb" || break
                    alter_show_columns "$tb"
                    read -r -p "Add another column (y/n)? " a || break
                    [[ $a == [Yy] ]] || break
                done
                ;;
            "Drop column(s)")
                alter_drop_columns "$tb" && alter_show_columns "$tb"
                ;;
            "Rename table")
                alter_rename_table "$tb" && tb=$ALTER_NEWNAME
                ;;
            "Show columns")
                alter_show_columns "$tb"
                ;;
            "Rename database")
                alter_rename_database
                ;;
            "Back")
                break
                ;;
            *)
                echo "Invalid choice"
                ;;
        esac
    done
}
