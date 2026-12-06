#!/usr/bin/bash
# Purpose: Delete rows by PK / by WHERE column = value (NULL allowed) / all rows

delete_from_table() {
    local tb meta header pkcol
    read -r -p "Table name: " tb || return
    resolve_table "$tb" || return
    tb=$TABLE
    meta=".${tb}_metadata"
    header=$(cut -d: -f1 "$meta" | paste -sd:)

    if [[ ! -s $tb ]]; then
        echo "No data"
        return
    fi

    pkcol=$(awk -F: '$3 == "PK" {print NR}' "$meta")

    local PS3="Delete> "
    local choice
    select choice in "Delete row by PK" "Delete where column = value" "Delete all rows" "Back"
    do
        case $choice in
            "Delete row by PK")
                local val
                if [[ -z $pkcol ]]; then
                    echo "This table has no PK"
                    continue
                fi

                read -r -p "PK value: " val || break
                if [[ -n $(awk -F: -v c="$pkcol" -v v="$val" '$c "" == v "" {print "yes"; exit}' "$tb") ]]; then
                    awk -F: -v c="$pkcol" -v v="$val" '$c "" != v ""' "$tb" > "$tb.tmp"
                    mv "$tb.tmp" "$tb"
                    echo "Row deleted"
                else
                    echo "No match"
                fi
                ;;

            "Delete where column = value")
                local wcol wn wname wv rows count ans
                read -r -p "WHERE column: " wcol || break
                wcol=$(trim "$wcol")
                wn=$(col_index "$meta" "$wcol")
                if [[ -z $wn ]]; then
                    echo "Column '$wcol' not found"
                    continue
                fi
                wname=$(col_name "$meta" "$wn")

                read -r -p "WHERE $wname = (value, or NULL): " wv || break
                wv=$(trim "$wv")
                if [[ -z $wv ]]; then
                    echo "Value required (type NULL to match empty values)"
                    continue
                fi
                if is_null_input "$wv"; then
                    wv=""
                fi

                rows=$(awk -F: -v c="$wn" -v v="$wv" '$c "" == v ""' "$tb")
                if [[ -z $rows ]]; then
                    echo "No match"
                    continue
                fi
                count=$(echo "$rows" | wc -l)

                echo "Rows to delete ($count):"
                print_table "$header" "$rows"
                read -r -p "Delete $count row(s) (y/n)? " ans || break
                if [[ $ans == [Yy] ]]; then
                    awk -F: -v c="$wn" -v v="$wv" '$c "" != v ""' "$tb" > "$tb.tmp"
                    mv "$tb.tmp" "$tb"
                    echo "$count row(s) deleted"
                else
                    echo "Cancelled"
                fi
                ;;

            "Delete all rows")
                local ans
                read -r -p "Delete ALL rows of $tb (y/n)? " ans || break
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
