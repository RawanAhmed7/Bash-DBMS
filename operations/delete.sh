#!/usr/bin/bash
# Purpose: Delete row by PK / all rows

delete_from_table() {
    read -p "Table name: " tb
    validate_name "$tb" || return
    
    if [[ ! -f $tb ]]; then
        echo "Table not found"
        return
    fi

    if [[ ! -s $tb ]]; then
        echo "No data"
        return
    fi

    local meta=".${tb}_metadata"
    local pkcol
    pkcol=$(awk -F: '$3=="PK"{print NR}' "$meta")

    local PS3="Delete> "
    select choice in "Delete row by PK" "Delete all rows" "Back"
    do
        case $choice in
            "Delete row by PK")
                if [[ -z $pkcol ]]; then
                    echo "This table has no PK"
                    continue
                fi

                read -p "PK value: " val
                if awk -F: -v c="$pkcol" -v v="$val" '$c==v{f=1} END{exit !f}' "$tb"; then
                    awk -F: -v c="$pkcol" -v v="$val" '$c!=v' "$tb" > "$tb.tmp" \
                        && mv "$tb.tmp" "$tb"
                    echo "Row deleted"
                else
                    echo "No match"
                fi
                ;;

            "Delete all rows")
                read -p "Delete ALL rows of $tb (y/n)? " ans
                if [[ $ans == [Yy] ]]; then
                    : > "$tb"
                    echo "All rows deleted"
                else
                    echo "Cancelled"
                fi
                break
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
