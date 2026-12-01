#!/usr/bin/bash
# Purpose: Table menu shown after Connect To Database
# Usage  : db_menu <path_to_db>

OPS_DIR="$(dirname "$(realpath "${BASH_SOURCE[0]}")")/operations"
source "$(dirname "$(realpath "${BASH_SOURCE[0]}")")/lib/validate.sh"
for f in "$OPS_DIR"/*.sh; do source "$f"; done

db_menu() {
    cd "$1" || return
    PS3="DB($(basename "$1"))> "
    select opt in "Create Table" "List Tables" "Drop Table" "Insert into Table" \
                  "Select From Table" "Delete From Table" "Update Table" "Back"
    do
        case $opt in
            "Create Table")       create_table ;;
            "List Tables")        list_tables ;;
            "Drop Table")         drop_table ;;
            "Insert into Table")  insert_into_table ;;
            "Select From Table")  select_from_table ;;
            "Delete From Table")  delete_from_table ;;
            "Update Table")       update_table ;;
            "Back") cd - >/dev/null; break ;;
            *) echo "Invalid choice" ;;
        esac
    done
}
