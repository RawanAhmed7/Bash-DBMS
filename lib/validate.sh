#!/usr/bin/bash
# Purpose: validation helpers used by every script

# validate_name <name>  -> return 0 if valid, 1 (with a message) otherwise
validate_name() {
    local name=$1
    if [[ -z $name ]]; then
        echo "Name cannot be empty"
        return 1
    fi
    if [[ ! $name =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]]; then
        echo "Invalid name: use letters, digits and _ only, and do not start with a digit"
        return 1
    fi
    return 0
}

# validate_type <value> <type>  -> return 0 if the value matches the type (silent)
validate_type() {
    local value=$1 type=$2
    [[ -z $value ]] && return 1
    case $type in
        int) [[ $value =~ ^-?[0-9]+$ ]] ;;
        str) [[ $value =~ ^[A-Za-z0-9][A-Za-z0-9_\ .@-]*$ ]] ;;
        *)   return 1 ;;
    esac
}

# pk_exists <table> <pk_col_number> <value>
# return 0 if the value already exists in the PK column, 1 otherwise (silent)
pk_exists() {
    awk -F: -v c="$2" -v v="$3" '$c==v{f=1} END{exit !f}' "$1"
}
