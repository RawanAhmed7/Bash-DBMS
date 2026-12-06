#!/usr/bin/bash
# Purpose: validation + helper functions used by every script

RESERVED_WORDS="select create alter update null exit insert delete drop table database from where set into values primary int str add rename column back list connect and or not"

to_lower() {
    printf '%s' "$1" | tr 'A-Z' 'a-z'
}

trim() {
    printf '%s\n' "$1" | sed 's/^ *//; s/ *$//'
}

validate_name() {
    local name=$1 lower word

    if [[ -z $name ]]; then
        echo "Name cannot be empty"
        return 1
    fi
    if [ ${#name} -gt 64 ]; then
        echo "Name is too long (max 64 characters)"
        return 1
    fi
    if [[ ! $name =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]]; then
        echo "Invalid name: use letters, digits and _ only, and do not start with a digit"
        return 1
    fi

    lower=$(to_lower "$name")
    for word in $RESERVED_WORDS; do
        if [[ $lower == "$word" ]]; then
            echo "'$name' is a reserved word and cannot be used as a name"
            return 1
        fi
    done
    return 0
}

validate_type() {
    local value=$1 type=$2
    [[ -z $value ]] && return 1
    case $type in
        int) [[ $value =~ ^(0|-?[1-9][0-9]*)$ ]] ;;
        str) [[ $value =~ ^[A-Za-z0-9][A-Za-z0-9_\ .@-]*$ ]] ;;
        float) [[ $value =~ ^-?(0|[1-9][0-9]*)(\.[0-9]+)?$ ]] ;;
        *)   return 1 ;;
    esac
}

is_null_input() {
    [[ -z $1 ]] && return 0
    [[ $(to_lower "$1") == "null" ]]
}

pk_exists() {
    local found
    found=$(awk -F: -v c="$2" -v v="$3" '$c "" == v "" {print "yes"; exit}' "$1")
    [[ -n $found ]]
}

find_ci() {
    local dir=$1 wanted entry
    wanted=$(to_lower "$2")

    for entry in $(ls "$dir"); do                 
        if [[ $(to_lower "$entry") == "$wanted" ]]; then
            echo "$entry"
            return 0
        fi
    done
    return 1
}

col_index() {
    local meta=$1 wanted n=0 name type pk
    wanted=$(to_lower "$2")

    while IFS=: read -r name type pk; do
        n=$((n + 1))
        if [[ $(to_lower "$name") == "$wanted" ]]; then
            echo "$n"
            return 0
        fi
    done < "$meta"
    return 1
}

col_name() {
    awk -F: -v n="$2" 'NR == n {print $1}' "$1"
}

resolve_table() {
    local real
    validate_name "$1" || return 1

    real=$(find_ci . "$1")
    if [[ -z $real ]]; then
        echo "Table '$1' not found"
        return 1
    fi
    if [[ ! -f .${real}_metadata ]]; then
        echo "Table '$real' is missing its metadata file"
        return 1
    fi
    TABLE=$real
}

show_null() {
    awk -F: -v OFS=: '{
        for (i = 1; i <= NF; i++)
            if ($i == "") $i = "NULL"
        print
    }'
}

print_table() {
    { printf '%s\n' "$1"; printf '%s\n' "$2" | show_null; } | column -t -s:
}
