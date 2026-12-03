#!/usr/bin/bash
# Purpose: UPDATE table SET col=value WHERE col=value (any column)

update_table() {
    read -r -p "Table name: " tb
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
    local -a names=() types=()
    local n t p pkcol=0 i=0
    while IFS=: read -r n t p; do
        names+=("$n")
        types+=("$t")
        i=$((i+1))
        [[ $p == "PK" ]] && pkcol=$i
    done < "$meta"

    local header
    header=$(IFS=:; echo "${names[*]}")

    # WHERE: which column and which value
    read -r -p "WHERE column: " wcol
    local wc=0
    for i in "${!names[@]}"; do
        [[ ${names[$i]} == "$wcol" ]] && wc=$((i+1))
    done
    if [[ $wc -eq 0 ]]; then
        echo "Column not found"
        return
    fi

    read -r -p "WHERE $wcol = " wv

    local count
    count=$(WV="$wv" awk -F: -v c="$wc" '$c==ENVIRON["WV"]{n++} END{print n+0}' "$tb")
    if [[ $count -eq 0 ]]; then
        echo "No match"
        return
    fi

    echo "Matching rows ($count):"
    { echo "$header"; WV="$wv" awk -F: -v c="$wc" '$c==ENVIRON["WV"]' "$tb"; } | column -t -s:

    # SET: which column and the new value ---
    read -r -p "SET column: " scol
    local sc=0
    for i in "${!names[@]}"; do
        [[ ${names[$i]} == "$scol" ]] && sc=$((i+1))
    done
    if [[ $sc -eq 0 ]]; then
        echo "Column not found"
        return
    fi
    local type=${types[$((sc-1))]}

    read -r -p "New value ($type): " new
    if [[ -z $new ]]; then
        echo "Value cannot be empty"
        return
    fi
    if [[ $new == *:* ]]; then
        echo "Value cannot contain ':'"
        return
    fi
    if ! validate_type "$new" "$type"; then
        echo "Invalid value, expected $type"
        return
    fi

    # PK rules: only when we are changing the PK column 
    if [[ $sc -eq $pkcol ]]; then
        if [[ $count -gt 1 ]]; then
            echo "Cannot set the same PK value on $count rows"
            return
        fi
        local oldpk
        oldpk=$(WV="$wv" awk -F: -v w="$wc" -v p="$pkcol" '$w==ENVIRON["WV"]{print $p}' "$tb")
        if [[ $new != "$oldpk" ]] && pk_exists "$tb" "$pkcol" "$new"; then
            echo "PK already exists"
            return
        fi
    fi

    # confirm when more than one row will change 
    if [[ $count -gt 1 ]]; then
        read -r -p "Update $count rows (y/n)? " ans
        if [[ $ans != [Yy] ]]; then
            echo "Cancelled"
            return
        fi
    fi

    # apply: write to tmp then mv (the original is safe if interrupted) 
    WV="$wv" NV="$new" awk -F: -v OFS=: -v wc="$wc" -v sc="$sc" \
        '$wc==ENVIRON["WV"]{$sc=ENVIRON["NV"]}1' "$tb" > "$tb.tmp" \
        && mv "$tb.tmp" "$tb"

    echo "$count row(s) updated:"
    local key=$wv
    [[ $sc -eq $wc ]] && key=$new
    { echo "$header"; WV="$key" awk -F: -v c="$wc" '$c==ENVIRON["WV"]' "$tb"; } | column -t -s:
}
