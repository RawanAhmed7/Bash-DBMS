#!/usr/bin/bash
shopt -s extglob 
# Purpose: Main Menu (Create / List / Connect / Drop Database)


BASE="$(dirname "$(realpath "$0")")"
DB_ROOT="$BASE/databases"
mkdir -p "$DB_ROOT"

source "$BASE/lib/validate.sh"
for f in "$BASE"/operations/*.sh ; do
source "$f"
done


source "$BASE/db_menu.sh"

PS3="Main Menu> "
select opt in "Create Database" "List Databases" "Connect To Database" "Drop Database" "Exit"
do
    case $opt in
        "Create Database")    create_db ;;
        "List Databases")      echo list_dbs ;;
        "Connect To Database") echo connect_db ;;
        "Drop Database")       echo drop_db ;;
        "Exit") break ;;
        *) echo "Invalid choice" ;;
    esac
done
