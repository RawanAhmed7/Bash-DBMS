#!/usr/bin/bash
# Purpose: Select all / by PK / some columns, formatted with column -

select_from_table() {
    read -p "Table name: " tb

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
    select choice in "All rows" "By PK" "Some columns" "Back"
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
                    read -p "PK value: " val
                    local row
                    row=$(awk -F: -v c="$pkcol" -v v="$val" '$c==v' "$tb")
                    if [[ -z $row ]]; then
                        echo "No match"
                    else
                        { echo "$header"; echo "$row"; } | column -t -s:
                    fi
                fi
                ;;

            "Some columns")
                read -p "Column names (comma separated, e.g. name,age): " input
                if [[ -z $input ]]; then
                    echo "No columns entered"
                    continue
                fi

                IFS=',' read -ra cols <<< "$input"

                local colnums="" outheader="" ok=1 num name
                for name in "${cols[@]}"; do
                    name=$(echo "$name" | xargs)       # remove extra spaces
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

            "Back")
                break
                ;;

            *)
                echo "Invalid choice"
                ;;
        esac
    done
}
