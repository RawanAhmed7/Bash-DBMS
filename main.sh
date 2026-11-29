#!/usr/bin/bash
# File   : main.sh
# Owner  : A
# Purpose: Main Menu (Create / List / Connect / Drop Database)

shopt -s extglob
BASE="$(dirname "$(realpath "$0")")"
DB_ROOT="$BASE/databases"
mkdir -p "$DB_ROOT"

source "$BASE/lib/validate.sh"
source "$BASE/db_menu.sh"

PS3="Main Menu> "
select opt in "Create Database" "List Databases" "Connect To Database" "Drop Database" "Exit"
do
    case $opt in
        "Create Database")     echo "TODO" ;;
        "List Databases")      echo "TODO" ;;
        "Connect To Database") echo "TODO" ;;
        "Drop Database")       echo "TODO" ;;
        "Exit") break ;;
        *) echo "Invalid choice" ;;
    esac
done
