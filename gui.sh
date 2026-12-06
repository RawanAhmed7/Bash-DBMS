#!/usr/bin/bash
shopt -s extglob

BASE="$(dirname "$(realpath "$0")")"
DB_ROOT="${DB_ROOT:-$BASE/databases}"
mkdir -p "$DB_ROOT"

if ! command -v zenity >/dev/null 2>&1; then
    echo "Zenity is required. Install it with: sudo apt install zenity"
    exit 1
fi

if ! command -v perl >/dev/null 2>&1; then
    echo "Perl is required. Install it with: sudo apt install perl"
    exit 1
fi

APP="Bash DBMS"
OUT_FILE=$(mktemp)
LOAD_DIR=$(mktemp -d)
trap 'rm -rf "$OUT_FILE" "$LOAD_DIR"' EXIT

flush_output() {
    local text
    text=$(<"$OUT_FILE")
    : > "$OUT_FILE"
    [[ -n $text ]] || return 0

    if [[ $text == *$'\n'* ]]; then
        printf '%s\n' "$text" | zenity --text-info --title="$APP" --font="monospace 11" \
            --width=560 --height=380 --ok-label="Close" 2>/dev/null
    else
        zenity --info --title="$APP" --no-markup --text="$text" --width=380 2>/dev/null
    fi
    return 0
}

gui_menu() {
    local __var=$1 __text __choice
    shift
    __text=${PS3%> }

    flush_output
    __choice=$(zenity --list --hide-header --title="$APP" --no-markup --text="$__text" \
        --column="Option" --width=380 --height=420 "$@" 2>/dev/null) || {
        printf -v "$__var" '%s' ""
        return 1
    }
    printf -v "$__var" '%s' "$__choice"
}

pick_one() {
    local text=$1
    shift
    zenity --list --hide-header --title="$APP" --no-markup --text="$text" \
        --column="Name" --width=380 --height=400 "$@" 2>/dev/null
}

columns_of() {
    local meta=".${tb:-$TABLE}_metadata"
    [[ -f $meta ]] || meta=".${TABLE}_metadata"
    [[ -f $meta ]] || return 1
    cut -d: -f1 "$meta"
}

read() {
    local prompt="" var="" i text answer pending
    local -a args=("$@") items

    for (( i = 0; i < ${#args[@]}; i++ )); do
        case ${args[i]} in
            -p) prompt=${args[i+1]}; i=$((i + 1)) ;;
            -*) ;;
            *)  var=${args[i]} ;;
        esac
    done

    if [[ -z $prompt ]]; then
        builtin read "$@"
        return
    fi

    pending=$(<"$OUT_FILE")
    if [[ $pending == *$'\n'* ]]; then
        flush_output
        pending=""
    else
        : > "$OUT_FILE"
    fi

    text=${prompt//" (y/n)"/}
    text=${text%": "}
    text=${text% }
    [[ -n $pending ]] && text="$pending"$'\n\n'"$text"

    case $prompt in
        *"(y/n)"*)
            if zenity --question --title="$APP" --no-markup --text="$text" \
                --ok-label="Yes" --cancel-label="No" --width=380 2>/dev/null; then
                answer=y
            else
                answer=n
            fi
            ;;

                "Datatype ("*"): ")
            answer=$(pick_one "$text" int float str) || return 1
            [[ -n $answer ]] || return 1
            ;;

        "Table name: ")
            answer=""
            if [[ ${FUNCNAME[1]} != create_table ]]; then
                mapfile -t items < <(list_tables)
                if [[ ${items[0]} != "No tables" ]]; then
                    answer=$(pick_one "$text" "${items[@]}") || return 1
                    [[ -n $answer ]] || return 1
                fi
            fi
            if [[ -z $answer ]]; then
                answer=$(zenity --entry --title="$APP" --no-markup --text="$text" --width=380 2>/dev/null) || return 1
            fi
            ;;

        "Database name: ")
            answer=""
            if [[ ${FUNCNAME[1]} != create_db ]]; then
                mapfile -t items < <(list_dbs)
                if [[ ${items[0]} != "No databases yet" ]]; then
                    answer=$(pick_one "$text" "${items[@]}") || return 1
                    [[ -n $answer ]] || return 1
                fi
            fi
            if [[ -z $answer ]]; then
                answer=$(zenity --entry --title="$APP" --no-markup --text="$text" --width=380 2>/dev/null) || return 1
            fi
            ;;

        "WHERE column: "|"SET column: "|"Column to drop: ")
            answer=""
            mapfile -t items < <(columns_of)
            if (( ${#items[@]} > 0 )); then
                answer=$(pick_one "$text" "${items[@]}") || return 1
                [[ -n $answer ]] || return 1
            else
                answer=$(zenity --entry --title="$APP" --no-markup --text="$text" --width=380 2>/dev/null) || return 1
            fi
            ;;

        "Column names"*)
            mapfile -t items < <(columns_of)
            if (( ${#items[@]} > 0 )); then
                local -a rows=()
                for i in "${items[@]}"; do rows+=(FALSE "$i"); done
                answer=$(zenity --list --checklist --title="$APP" --no-markup \
                    --text="Select the columns to display" --column="" --column="Column" \
                    --separator="," --width=380 --height=400 "${rows[@]}" 2>/dev/null) || return 1
            else
                answer=$(zenity --entry --title="$APP" --no-markup --text="$text" --width=380 2>/dev/null) || return 1
            fi
            ;;

        *)
            answer=$(zenity --entry --title="$APP" --no-markup --text="$text" --width=380 2>/dev/null) || return 1
            ;;
    esac

    printf -v "$var" '%s' "$answer"
}

load_script() {
    local rel=$1
    mkdir -p "$LOAD_DIR/$(dirname "$rel")"
    perl -0pe 's/^([ \t]*)select\s+(\w+)\s+in\s+((?:[^\n\\]|\\\n)*)/$1while gui_menu $2 $3/mg' "$BASE/$rel" > "$LOAD_DIR/$rel"
    source "$LOAD_DIR/$rel"
}

load_script lib/validate.sh
for f in "$BASE"/operations/*.sh; do
    load_script "operations/$(basename "$f")"
done
load_script db_menu.sh

print_table() {
    local header=$1 rows=$2 ncols pending i width
    local -a hdr cols cells

    IFS=: builtin read -ra hdr <<< "$header"
    ncols=${#hdr[@]}
    for i in "${hdr[@]}"; do
        cols+=(--column="$i")
    done

    mapfile -t cells < <(printf '%s\n' "$rows" | awk -F: -v n="$ncols" '
        { for (i = 1; i <= n; i++) print ($i == "" ? "NULL" : $i) }')

    pending=$(<"$OUT_FILE")
    : > "$OUT_FILE"

    width=$(( ncols * 150 + 100 ))
    (( width < 480 )) && width=480
    (( width > 1100 )) && width=1100

    zenity --list --title="$APP" --no-markup --text="$pending" "${cols[@]}" \
        --width=$width --height=420 --ok-label="Close" --cancel-label="Back" \
        -- "${cells[@]}" >/dev/null 2>&1
    return 0
}

run_op() {
    "$@" >> "$OUT_FILE"
    flush_output
}

while PS3="Main Menu> " gui_menu opt "Create Database" "List Databases" "Connect To Database" "Drop Database" "Exit"
do
    case $opt in
        "Create Database")      run_op create_db ;;
        "List Databases")       run_op list_dbs ;;
        "Connect To Database")  run_op connect_db ;;
        "Drop Database")        run_op drop_db ;;
        "Exit")                 break ;;
    esac
done
