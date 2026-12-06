#!/usr/bin/bash
# Purpose: UPDATE table SET col=value WHERE col=value  (the value can be NULL)

update_table() {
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

    local types=() n t p pkcol=0 i=0
    while IFS=: read -r n t p; do
        types+=("$t")
        i=$((i + 1))
        if [[ $p == "PK" ]]; then
            pkcol=$i
        fi
    done < "$meta"

    local wcol wn wname wv count rows
    read -r -p "WHERE column: " wcol || return
    wcol=$(trim "$wcol")
    wn=$(col_index "$meta" "$wcol")
    if [[ -z $wn ]]; then
        echo "Column '$wcol' not found"
        return
    fi
    wname=$(col_name "$meta" "$wn")

    read -r -p "WHERE $wname = (value, or NULL): " wv || return
    wv=$(trim "$wv")
    if [[ -z $wv ]]; then
        echo "Value required (type NULL to match empty values)"
        return
    fi
    if is_null_input "$wv"; then
        wv=""
    fi

    rows=$(awk -F: -v c="$wn" -v v="$wv" '$c "" == v ""' "$tb")
    if [[ -z $rows ]]; then
        echo "No match"
        return
    fi
    count=$(echo "$rows" | wc -l)

    echo "Matching rows ($count):"
    print_table "$header" "$rows"

    # ---- SET: which column and the new value
    local scol sc type new
    read -r -p "SET column: " scol || return
    scol=$(trim "$scol")
    sc=$(col_index "$meta" "$scol")
    if [[ -z $sc ]]; then
        echo "Column '$scol' not found"
        return
    fi
    type=${types[sc-1]}

    read -r -p "New value ($type, Enter = NULL): " new || return
    if [[ $new == *:* ]]; then
        echo "Value cannot contain ':'"
        return
    fi
    if is_null_input "$new"; then
        if [[ $sc -eq $pkcol ]]; then
            echo "Primary key cannot be NULL"
            return
        fi
        new=""
    elif ! validate_type "$new" "$type"; then
        echo "Invalid value, expected $type"
        return
    fi

    if [[ $sc -eq $pkcol ]]; then
        if [[ $count -gt 1 ]]; then
            echo "Cannot set the same PK value on $count rows"
            return
        fi
        local oldpk
        oldpk=$(awk -F: -v w="$wn" -v v="$wv" -v p="$pkcol" '$w "" == v "" {print $p}' "$tb")
        if [[ $new != "$oldpk" ]] && pk_exists "$tb" "$pkcol" "$new"; then
            echo "PK already exists"
            return
        fi
    fi

    if [[ $count -gt 1 ]]; then
        local ans
        read -r -p "Update $count rows (y/n)? " ans || return
        if [[ $ans != [Yy] ]]; then
            echo "Cancelled"
            return
        fi
    fi

    awk -F: -v OFS=: -v w="$wn" -v v="$wv" -v s="$sc" -v nv="$new" \
        '$w "" == v "" {$s = nv} 1' "$tb" > "$tb.tmp"

    if grep -qE '^:*$' "$tb.tmp"; then
        rm -f "$tb.tmp"
        echo "Update cancelled: a row cannot have all values NULL"
        return
    fi
    mv "$tb.tmp" "$tb"
    
    echo "$count row(s) updated:"
    local key=$wv
    if [[ $sc -eq $wn ]]; then
        key=$new                        
    fi
    rows=$(awk -F: -v c="$wn" -v v="$key" '$c "" == v ""' "$tb")
    print_table "$header" "$rows"
}
