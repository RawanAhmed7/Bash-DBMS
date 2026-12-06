#!/usr/bin/bash
# Purpose: Select all / by PK / some columns / WHERE column = value (empty values shown as NULL)

select_from_table() {
    local tb meta header
    read -r -p "Table name: " tb || return
    resolve_table "$tb" || return
    tb=$TABLE
    meta=".${tb}_metadata"
    header=$(cut -d: -f1 "$meta" | paste -sd:)

    if [[ ! -s $tb ]]; then
        echo "No data"
        return
    fi

    local PS3="Select> "
    local choice
    select choice in "All rows" "By PK" "Some columns" "Where column = value" "Back"
    do
        case $choice in
            "All rows")
                print_table "$header" "$(cat "$tb")"
                ;;

            "By PK")
                local pkcol val row
                pkcol=$(awk -F: '$3 == "PK" {print NR}' "$meta")
                if [[ -z $pkcol ]]; then
                    echo "This table has no PK"
                else
                    read -r -p "PK value: " val || break
                    row=$(awk -F: -v c="$pkcol" -v v="$val" '$c "" == v ""' "$tb")
                    if [[ -z $row ]]; then
                        echo "No match"
                    else
                        print_table "$header" "$row"
                    fi
                fi
                ;;

            "Some columns")
                local input name num colnums outheader ok rows
                local -a cols
                read -r -p "Column names (comma separated, e.g. name,age): " input || break
                if [[ -z $input ]]; then
                    echo "No columns entered"
                    continue
                fi

                # turn the typed names into column numbers (1,3) and a header (id:age)
                IFS=',' read -ra cols <<< "$input"
                colnums=""
                outheader=""
                ok=1
                for name in "${cols[@]}"; do
                    name=$(trim "$name")
                    num=$(col_index "$meta" "$name")
                    if [[ -z $num ]]; then
                        echo "Column '$name' not found"
                        ok=0
                        break
                    fi
                    colnums="$colnums $num"
                    outheader="$outheader:$(col_name "$meta" "$num")"
                done

                if [[ $ok -eq 1 ]]; then
                    rows=$(awk -F: -v cols="$colnums" '
                        BEGIN { n = split(cols, c, " ") }
                        {
                            line = $(c[1])
                            for (i = 2; i <= n; i++)
                                line = line ":" $(c[i])
                            print line
                        }' "$tb")
                    print_table "${outheader#:}" "$rows"
                fi
                ;;

            "Where column = value")
                local wcol wn wname wv rows count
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
                    echo "Value required (type NULL to find empty values)"
                    continue
                fi
                if is_null_input "$wv"; then
                    wv=""                    
                fi

                rows=$(awk -F: -v c="$wn" -v v="$wv" '$c "" == v ""' "$tb")
                if [[ -z $rows ]]; then
                    echo "No match"
                else
                    count=$(echo "$rows" | wc -l)
                    echo "$count row(s) found:"
                    print_table "$header" "$rows"
                fi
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
