#!/usr/bin/bash
# File   : gui.sh
# Purpose: Zenity GUI for the Bash DBMS (same storage format as the CLI)
shopt -s extglob

BASE="$(dirname "$(realpath "$0")")"
DB_ROOT="$BASE/databases"
mkdir -p "$DB_ROOT"
source "$BASE/lib/validate.sh"

TITLE="Bash DBMS"
command -v zenity >/dev/null || { echo "Install zenity first"; exit 1; }
[[ -n $DISPLAY || -n $WAYLAND_DISPLAY ]] || { echo "No graphical session found"; exit 1; }

# ================= helpers =================
info()    { zenity --info     --title="$TITLE" --width=320 --text="$1"; }
error()   { zenity --error    --title="$TITLE" --width=320 --text="$1"; }
ask()     { zenity --entry    --title="$TITLE" --width=320 --text="$1"; }   # exit 1 on Cancel
confirm() { zenity --question --title="$TITLE" --width=320 --text="$1"; }

pick_from() {   # pick_from <text> <item>...   -> prints chosen item
    local text="$1"; shift
    zenity --list --title="$TITLE" --text="$text" --column="Choose" \
           --width=350 --height=350 "$@"
}

pick_db() {
    local dbs=() d
    for d in "$DB_ROOT"/*/; do [[ -d $d ]] && dbs+=("$(basename "$d")"); done
    (( ${#dbs[@]} )) || { error "No databases yet"; return 1; }
    pick_from "$1" "${dbs[@]}"
}

pick_table() {   # runs inside the connected database folder
    local ts=() f
    for f in *; do [[ -f $f ]] && ts+=("$f"); done
    (( ${#ts[@]} )) || { error "No tables in this database"; return 1; }
    pick_from "$1" "${ts[@]}"
}

# load_meta <table> -> fills META_NAMES, META_TYPES, META_PKS
load_meta() {
    META_NAMES=(); META_TYPES=(); META_PKS=()
    local n ty pk
    while IFS=: read -r n ty pk; do
        META_NAMES+=("$n"); META_TYPES+=("$ty"); META_PKS+=("$pk")
    done < ".${1}_metadata"
}

pk_index() {   # prints the PK column number (1-based) of the loaded meta
    local i
    for i in "${!META_PKS[@]}"; do
        [[ ${META_PKS[i]} == PK ]] && { echo $((i+1)); return 0; }
    done
    return 1
}

# find_row <table> <col_number> <value> -> prints the first matching row
find_row() {
    V="$3" awk -F: -v c="$2" '$c==ENVIRON["V"]{print; exit}' "$1"
}

# show_grid <title>  (column names in GRID_COLS, cells on stdin, one per line)
show_grid() {
    local args=() c cells=()
    for c in "${GRID_COLS[@]}"; do args+=(--column="$c"); done
    mapfile -t cells
    zenity --list --title="$1" "${args[@]}" "${cells[@]}" \
           --width=700 --height=450 >/dev/null
}

# ================= database operations =================
create_db_gui() {
    local name
    name=$(ask "Database name:") || return
    validate_name "$name" || { error "Invalid name: letters, digits and _ only, not starting with a digit"; return; }
    [[ -d "$DB_ROOT/$name" ]] && { error "Database '$name' already exists"; return; }
    mkdir "$DB_ROOT/$name" && info "Database '$name' created"
}

list_dbs_gui() {
    local dbs=() d
    for d in "$DB_ROOT"/*/; do [[ -d $d ]] && dbs+=("$(basename "$d")"); done
    (( ${#dbs[@]} )) || { info "No databases yet"; return; }
    pick_from "Databases" "${dbs[@]}" >/dev/null
}

connect_db_gui() {
    local name
    name=$(pick_db "Connect to:") || return
    ( table_menu "$DB_ROOT/$name" )       # subshell: cd is discarded on exit
}

drop_db_gui() {
    local name
    name=$(pick_db "Choose the database to drop:") || return
    if confirm "Delete database '$name' and all its tables?"; then
        if rm -r "$DB_ROOT/$name"; then info "Database '$name' dropped"
        else error "Failed to drop '$name'"; fi
    else
        info "Drop of '$name' cancelled"
    fi
}

# ================= table operations =================
create_table_gui() {
    local t n i cname ctype pk tmp meta pk_set=0 names=()
    t=$(ask "Table name:") || return
    validate_name "$t" || { error "Invalid table name"; return; }
    meta=".${t}_metadata"
    [[ -e $t || -e $meta ]] && { error "Table '$t' already exists"; return; }

    n=$(ask "Number of columns:") || return
    [[ $n == +([0-9]) && $n -gt 0 ]] || { error "Invalid number"; return; }

    tmp=$(mktemp)
    for (( i=1; i<=n; i++ )); do
        while true; do
            cname=$(ask "Column $i name:") || { rm -f "$tmp"; return; }
            validate_name "$cname" || { error "Invalid column name"; continue; }
            [[ " ${names[*]} " == *" $cname "* ]] && { error "Duplicate column"; continue; }
            break
        done
        names+=("$cname")

        ctype=$(pick_from "Type of '$cname':" int str) || { rm -f "$tmp"; return; }

        pk=""
        if (( !pk_set )); then
            if (( i == n )); then
                info "No primary key chosen yet, so '$cname' will be the primary key."
                pk="PK"; pk_set=1
            elif confirm "Make '$cname' the primary key?"; then
                pk="PK"; pk_set=1
            fi
        fi
        echo "$cname:$ctype:$pk" >> "$tmp"
    done

    if mv "$tmp" "$meta" && touch "$t"; then
        info "Table '$t' created"
    else
        error "Failed to create table '$t'"; rm -f "$tmp" "$meta" "$t"
    fi
}

list_tables_gui() {
    local ts=() f
    for f in *; do [[ -f $f ]] && ts+=("$f"); done
    (( ${#ts[@]} )) || { info "No tables"; return; }
    pick_from "Tables" "${ts[@]}" >/dev/null
}

drop_table_gui() {
    local t
    t=$(pick_table "Table to drop:") || return
    if confirm "Delete table '$t'?"; then
        if rm -f -- "$t" ".${t}_metadata"; then info "Table '$t' dropped"
        else error "Failed to drop '$t'"; fi
    else
        info "Drop of '$t' cancelled"
    fi
}

insert_gui() {
    local t i v values=()
    t=$(pick_table "Insert into:") || return
    [[ -f ".${t}_metadata" ]] || { error "Metadata for '$t' not found"; return; }
    load_meta "$t"

    for i in "${!META_NAMES[@]}"; do
        while true; do
            v=$(ask "${META_NAMES[i]} (${META_TYPES[i]}):") || return
            validate_type "$v" "${META_TYPES[i]}" || { error "Invalid ${META_TYPES[i]} value"; continue; }
            if [[ ${META_PKS[i]} == PK ]] && pk_exists "$t" $((i+1)) "$v"; then
                error "Primary key '$v' already exists"; continue
            fi
            break
        done
        values+=("$v")
    done
    ( IFS=:; echo "${values[*]}" ) >> "$t"
    info "Row inserted into '$t'"
}

# ---------- select ----------
select_gui() {
    local t mode
    t=$(pick_table "Select from:") || return
    [[ -f ".${t}_metadata" ]] || { error "Metadata for '$t' not found"; return; }
    [[ -s $t ]] || { info "Table '$t' is empty"; return; }
    load_meta "$t"

    while true; do
        mode=$(pick_from "Select from '$t':" "All rows" "By PK" "Some columns" "Back") || return
        case $mode in
            "All rows")     select_all "$t" ;;
            "By PK")        select_by_pk "$t" ;;
            "Some columns") select_cols "$t" ;;
            "Back")         return ;;
        esac
    done
}

select_all() {
    GRID_COLS=("${META_NAMES[@]}")
    awk -F: '{for(i=1;i<=NF;i++) print $i}' "$1" | show_grid "$1 - all rows"
}

select_by_pk() {
    local t="$1" pkc val row
    pkc=$(pk_index) || { error "This table has no PK"; return; }
    val=$(ask "${META_NAMES[pkc-1]} value:") || return
    row=$(find_row "$t" "$pkc" "$val")
    [[ -n $row ]] || { error "No row with ${META_NAMES[pkc-1]} = $val"; return; }
    GRID_COLS=("${META_NAMES[@]}")
    echo "$row" | awk -F: '{for(i=1;i<=NF;i++) print $i}' | show_grid "$t - row $val"
}

select_cols() {
    local t="$1" chosen sel=() idx=() name i
    chosen=$(zenity --list --multiple --separator=":" --title="$TITLE" \
             --text="Choose the columns to show:" --column="Column" \
             --width=350 --height=350 "${META_NAMES[@]}") || return
    IFS=: read -ra sel <<< "$chosen"
    (( ${#sel[@]} )) || { error "No column chosen"; return; }

    for name in "${sel[@]}"; do
        for i in "${!META_NAMES[@]}"; do
            [[ ${META_NAMES[i]} == "$name" ]] && idx+=($((i+1)))
        done
    done

    GRID_COLS=("${sel[@]}")
    awk -F: -v list="$(IFS=,; echo "${idx[*]}")" \
        'BEGIN{n=split(list,a,",")} {for(i=1;i<=n;i++) print $(a[i])}' "$t" \
        | show_grid "$t - selected columns"
}

# ---------- delete ----------
delete_gui() {
    local t pkc val tmp
    t=$(pick_table "Delete from:") || return
    [[ -f ".${t}_metadata" ]] || { error "Metadata for '$t' not found"; return; }
    load_meta "$t"
    pkc=$(pk_index) || { error "This table has no PK"; return; }

    val=$(ask "${META_NAMES[pkc-1]} of the row to delete:") || return
    [[ -n $(find_row "$t" "$pkc" "$val") ]] || { error "No row with ${META_NAMES[pkc-1]} = $val"; return; }

    if confirm "Delete the row with ${META_NAMES[pkc-1]} = $val?"; then
        tmp=$(mktemp)
        V="$val" awk -F: -v c="$pkc" '$c!=ENVIRON["V"]' "$t" > "$tmp" && mv "$tmp" "$t"
        info "Row deleted"
    else
        info "Delete cancelled"
    fi
}

# ---------- update ----------
update_gui() {
    local t pkc val row col ci old new tmp i
    t=$(pick_table "Update table:") || return
    [[ -f ".${t}_metadata" ]] || { error "Metadata for '$t' not found"; return; }
    load_meta "$t"
    pkc=$(pk_index) || { error "This table has no PK"; return; }

    val=$(ask "${META_NAMES[pkc-1]} of the row to update:") || return
    row=$(find_row "$t" "$pkc" "$val")
    [[ -n $row ]] || { error "No row with ${META_NAMES[pkc-1]} = $val"; return; }

    col=$(pick_from "Column to update:" "${META_NAMES[@]}") || return
    for i in "${!META_NAMES[@]}"; do
        [[ ${META_NAMES[i]} == "$col" ]] && ci=$((i+1))
    done
    old=$(echo "$row" | cut -d: -f"$ci")

    while true; do
        new=$(ask "New value for '$col' (${META_TYPES[ci-1]}), current: $old") || return
        validate_type "$new" "${META_TYPES[ci-1]}" || { error "Invalid ${META_TYPES[ci-1]} value"; continue; }
        if (( ci == pkc )) && [[ $new != "$old" ]] && pk_exists "$t" "$pkc" "$new"; then
            error "Primary key '$new' already exists"; continue
        fi
        break
    done

    tmp=$(mktemp)
    V="$val" NV="$new" awk -F: -v OFS=: -v c="$pkc" -v u="$ci" \
        '$c==ENVIRON["V"]{$u=ENVIRON["NV"]} 1' "$t" > "$tmp" && mv "$tmp" "$t"
    info "Row updated"
}

# ================= menus =================
table_menu() {
    cd "$1" || return
    local choice
    while true; do
        choice=$(zenity --list --title="$TITLE - $(basename "$1")" --text="Table Menu" \
                 --column="Action" "Create Table" "List Tables" "Drop Table" \
                 "Insert into Table" "Select From Table" "Delete From Table" \
                 "Update Table" "Back" --width=350 --height=420) || return
        case $choice in
            "Create Table")      create_table_gui ;;
            "List Tables")       list_tables_gui ;;
            "Drop Table")        drop_table_gui ;;
            "Insert into Table") insert_gui ;;
            "Select From Table") select_gui ;;
            "Delete From Table") delete_gui ;;
            "Update Table")      update_gui ;;
            "Back")              return ;;
        esac
    done
}

main_menu() {
    local choice
    while true; do
        choice=$(zenity --list --title="$TITLE" --text="Main Menu" \
                 --column="Action" "Create Database" "List Databases" \
                 "Connect To Database" "Drop Database" "Exit" \
                 --width=350 --height=350) || exit 0
        case $choice in
            "Create Database")     create_db_gui ;;
            "List Databases")      list_dbs_gui ;;
            "Connect To Database") connect_db_gui ;;
            "Drop Database")       drop_db_gui ;;
            "Exit")                exit 0 ;;
        esac
    done
}

main_menu
