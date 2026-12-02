#!/usr/bin/bash
# Purpose: Select all / by PK / some columns / WHERE column = value, formatted with column -

select_from_table() {
    read -r -p "Table name: " tb

    validate_name "$tb" || return

    if [[ ! -f $tb ]]; then
        echo "Table not found"
        return
    fi

    local meta=".${tb}_metadata"
    local header
    header=$(cut -d: -f1 "$meta" | paste -sd:)

    if [[ ! -s $tb ]]; then
        echo "No data"
        return
    fi

    local PS3="Select> "
    select choice in "All rows" "By PK" "Some columns" "Where column = value" "Back"
    do
        case $choice in
            "All rows")
                { echo "$header"; cat "$tb"; } | column -t -s:
                ;;

            "By PK")
                local pkcol
                pkcol=$(awk -F: '$3=="PK"{print NR}' "$meta")
                if [[ -z $pkcol ]]; then
                    echo "This table has no PK"
                else
                    read -r -p "PK value: " val
                    local row
                    row=$(V="$val" awk -F: -v c="$pkcol" '$c ""==ENVIRON["V"]' "$tb")
                    if [[ -z $row ]]; then
                        echo "No match"
                    else
                        { echo "$header"; echo "$row"; } | column -t -s:
                    fi
                fi
                ;;

            "Some columns")
                read -r -p "Column names (comma separated, e.g. name,age): " input
                if [[ -z $input ]]; then
                    echo "No columns entered"
                    continue
                fi

                IFS=',' read -ra cols <<< "$input"

                local colnums="" outheader="" ok=1 num name
                for name in "${cols[@]}"; do
                    name=$(sed 's/^ *//;s/ *$//' <<< "$name")   # trim spaces
                    num=$(awk -F: -v n="$name" '$1==n{print NR}' "$meta")
                    if [[ -z $num ]]; then
                        echo "Column '$name' not found"
                        ok=0
                        break
                    fi
                    colnums+="${colnums:+,}$num"
                    outheader+="${outheader:+:}$name"
                done

                if [[ $ok -eq 1 ]]; then
                    {
                        echo "$outheader"
                        awk -F: -v cols="$colnums" '
                            BEGIN { n = split(cols, c, ",") }
                            {
                                line = ""
                                for (i = 1; i <= n; i++)
                                    line = line (i > 1 ? ":" : "") $(c[i])
                                print line
                            }' "$tb"
                    } | column -t -s:
                fi
                ;;

            "Where column = value")
                local wcol wc wv rows count
                read -r -p "WHERE column: " wcol
                wcol=$(sed 's/^ *//;s/ *$//' <<< "$wcol")      # trim spaces
                wc=$(awk -F: -v n="$wcol" '$1==n{print NR; exit}' "$meta")
                if [[ -z $wc ]]; then
                    echo "Column '$wcol' not found"
                    continue
                fi

                read -r -p "WHERE $wcol = " wv
                if [[ -z $wv ]]; then
                    echo "Value cannot be empty"
                    continue
                fi

                # string comparison, so 01 and 1 are different values
                rows=$(WV="$wv" awk -F: -v c="$wc" '$c ""==ENVIRON["WV"]' "$tb")
                if [[ -z $rows ]]; then
                    echo "No match"
                else
                    count=$(wc -l <<< "$rows")
                    echo "$count row(s) found:"
                    { echo "$header"; echo "$rows"; } | column -t -s:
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
