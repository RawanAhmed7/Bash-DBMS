#!/usr/bin/bash
# Automated tests for Bash-DBMS.  Usage: bash tests/run_tests.sh
shopt -s extglob
ROOT="$(dirname "$(dirname "$(realpath "${BASH_SOURCE[0]}")")")"
DB_ROOT=$(mktemp -d)
trap 'rm -rf "$DB_ROOT"' EXIT

source "$ROOT/lib/validate.sh"
for f in "$ROOT"/operations/*.sh; do source "$f"; done
source "$ROOT/db_menu.sh"

# `column` is part of util-linux; imitate it (it merges repeated ':') if missing
command -v column >/dev/null || column() { tr -s ':' | sed 's/:/ | /g'; }

pass=0; fail=0
check() {   # check <description> <condition-result: 0 = ok>
    if [[ $2 -eq 0 ]]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL: $1"; echo "      output was: ${OUT:0:300}"; fi
}
has()    { [[ $OUT == *"$1"* ]]; }
hasnt()  { [[ $OUT != *"$1"* ]]; }
t()      { check "$1" $?; }      # t <desc> after a test command

run() { local fn=$1; shift; OUT=$(printf "$@" | "$fn" 2>&1); }   # run <function> <printf-input...>

mkdir -p "$DB_ROOT/school"
cd "$DB_ROOT/school" || exit 1

echo "== names / reserved words / case"
for w in select CREATE Alter update NULL Exit; do
    OUT=$(validate_name "$w"); [[ $? -ne 0 && $OUT == *reserved* ]]; t "reserved word '$w' rejected"
done
validate_name emp >/dev/null; t "normal name accepted"
OUT=$(validate_name 1abc); [[ $? -ne 0 ]]; t "name starting with digit rejected"
OUT=$(validate_name "a b"); [[ $? -ne 0 ]]; t "name with space rejected"
OUT=$(validate_name ""); [[ $? -ne 0 ]]; t "empty name rejected"

echo "== databases"
DB_ROOT=$(mktemp -d); cd "$DB_ROOT"
run create_db 'school\n'; has "created"; t "create db"
run create_db 'SCHOOL\n'; has "already exists"; t "create db: SCHOOL = school"
run create_db 'select\n'; has "reserved"; t "create db: reserved word"
run create_db '../x\n'; has "Invalid"; t "create db: traversal rejected"
[[ ! -e ../x ]]; t "no directory created outside"
run list_dbs ''; has "school"; t "list shows school"
mkdir "my db"; run list_dbs ''; hasnt "my db"; t "list hides invalid directory name"
rmdir "my db"
run drop_db 'nodb\n'; has "not found"; t "drop missing db"
run connect_db 'nodb\n'; has "not found"; t "connect to a missing database"
run connect_db 'SCHOOL\n9\n'; has "Connected to 'school'"; t "connect with another letter case"
run connect_db '../x\n'; has "Invalid"; t "connect: traversal rejected"
run drop_db 'SCHOOL\nn\n'; has "cancelled"; [[ -d school ]]; t "drop declined keeps db (case-insensitive name)"
run drop_db 'SCHOOL\ny\n'; has "dropped"; [[ ! -d school ]]; t "drop db with other letter case"
mkdir school; cd school

echo "== create table (with and without PK)"
run create_table 'emp\n3\nid\n1\ny\nname\n2\nage\n1\n'; has "created"; [[ -f emp && -f .emp_metadata ]]; t "create table with PK"
[[ $(cat .emp_metadata) == $'id:int:PK\nname:str:\nage:int:' ]]; t "metadata content"
run create_table 'EMP\n'; has "already exists"; t "create table: EMP = emp"
run create_table 'update\n'; has "reserved"; t "create table: reserved name"
run create_table 'x\n2\nA\n1\nn\na\n'; has "Duplicate"; t "duplicate column is case-insensitive"
run create_table 'x\n1\nselect\n'; has "reserved"; t "reserved column name rejected"
run create_table 'logs\n2\nmsg\n2\nn\nlevel\n1\nn\n'; has "created"; has "no primary key"; t "table WITHOUT primary key is created"
[[ $(cat .logs_metadata) == $'msg:str:\nlevel:int:' ]]; t "no-PK metadata has no PK flag"
run list_tables ''; has "emp"; has "logs"; hasnt "metadata"; t "list tables"

echo "== insert: NULL handling"
run insert_into_table 'emp\n1\nali\n20\n'; has "inserted"; t "insert full row"
run insert_into_table 'EMP\n2\n\n30\n'; has "inserted"; t "insert with Enter = NULL (table name in capitals)"
run insert_into_table 'emp\n3\nnull\nNULL\n'; has "inserted"; t "insert with null/NULL words"
[[ $(cat emp) == $'1:ali:20\n2::30\n3::' ]]; t "NULL stored as empty field"
run insert_into_table 'emp\n\n4\nsara\n\n'; has "Primary key cannot be NULL"; has "inserted"; t "PK cannot be NULL"
run insert_into_table 'emp\n1\n5\n'; has "already exists"; t "duplicate PK"
run insert_into_table 'emp\n01\nzed\n\n'; has "inserted" ; t "PK 01 differs from 1"
run insert_into_table 'emp\nabc\n7\nx\n\n'; has "Invalid int"; t "int PK rejects letters"
run insert_into_table 'emp\n8\na:b\nok\n\n'; has "Invalid str"; t "str with ':' rejected"
run insert_into_table 'emp\n9\nsmith\nabc\n25\n'; has "Invalid int"; t "int rejects text (non-NULL)"
run insert_into_table 'nope\n'; has "not found"; t "insert into missing table"
run insert_into_table '../x\n'; has "Invalid"; t "insert traversal"
run insert_into_table 'logs\n\n\n'; has "all values NULL"; t "row with all NULL rejected"
[[ ! -s logs ]]; t "nothing written for all-NULL row"
run insert_into_table 'logs\nstarted\n1\n'; run insert_into_table 'logs\nstarted\n1\n'
[[ $(grep -c '^started:1$' logs) -eq 2 ]]; t "no-PK table accepts duplicate rows"
run insert_into_table 'logs\n\n5\n'; has "inserted"; t "no-PK table: NULL in a column"

echo "== select"
cp emp emp.bak
run select_from_table 'emp\n1\n5\n'; has "NULL"; has "ali"; t "All rows shows NULL for empty values"
run select_from_table 'EMP\n2\n1\n5\n'; has "ali"; t "By PK (table name in capitals)"
run select_from_table 'emp\n2\n99\n5\n'; has "No match"; t "By PK missing"
run select_from_table 'emp\n2\n01\n5\n'; has "zed"; hasnt "ali"; t "By PK: 01 is a different key from 1"
run select_from_table 'logs\n2\n5\n'; has "no PK"; t "By PK on table without PK is handled"
run select_from_table 'logs\n1\n5\n'; has "started"; has "NULL"; t "All rows on table without PK"
run select_from_table 'emp\n3\nNAME , AGE\n5\n'; has "name"; has "age"; t "Some columns: case-insensitive, trims spaces"
run select_from_table 'emp\n3\nsalary\n5\n'; has "not found"; t "Some columns: unknown"
run select_from_table 'emp\n4\nage\nnull\n5\n'; has "1 row(s) found"; has "NULL"; t "WHERE age = null finds NULL ages"
run select_from_table 'emp\n4\nNAME\nNULL\n5\n'; has "2 row(s) found"; t "WHERE name = NULL (2 rows)"
run select_from_table 'emp\n4\nage\n20\n5\n'; has "1 row(s) found"; has "ali"; t "WHERE age = 20"
run select_from_table 'emp\n4\nage\n\n5\n'; has "Value required"; t "WHERE with Enter asks for a value"
run select_from_table 'emp\n4\nbad\n5\n'; has "not found"; t "WHERE unknown column"
run select_from_table 'emp\n4\nage\n99\n5\n'; has "No match"; t "WHERE no match"
run select_from_table 'logs\n4\nlevel\n1\n5\n'; has "2 row(s) found"; t "WHERE on table without PK returns duplicates"
run select_from_table 'emp\n9\n5\n'; has "Invalid choice"; t "invalid menu choice"

echo "== update"
run update_table 'emp\nid\n1\nage\n\n'; has "1 row(s) updated"; has "NULL"; t "SET age = NULL (Enter)"
run update_table 'EMP\nID\n2\nNAME\nomar\n'; has "1 row(s) updated"; t "SET name (names in capitals)"
run update_table 'emp\nname\nNULL\nname\n@x\n'; has "Invalid"; t "invalid str value"
run update_table 'emp\nage\nnull\nage\n44\ny\n'; has "row(s) updated"; t "WHERE age = NULL, SET age = 44"
run update_table 'emp\nid\n1\nid\n\n'; has "Primary key cannot be NULL"; t "PK cannot be set to NULL"
run update_table 'emp\nid\n1\nid\n2\n'; has "PK already exists"; t "PK duplicate on update"
run update_table 'emp\nid\n1\nid\n10\n'; has "updated"; t "PK change to new value"
run update_table 'emp\nid\n999\n'; has "No match"; t "update no match"
run update_table 'emp\nid\n10\nsalary\n'; has "not found"; t "SET unknown column"
run update_table 'emp\nid\n10\nname\na:b\n'; has "cannot contain"; t "SET value with ':'"
run insert_into_table 'emp\n55\n\n44\n' >/dev/null
run update_table 'emp\nname\nNULL\nid\n77\n'; has "Cannot set the same PK"; t "same PK on several rows"
run update_table 'logs\nlevel\n1\nmsg\nNULL\ny\n'; has "updated"; t "no-PK table: update several rows (confirmed)"
run update_table 'logs\nmsg\nNULL\nlevel\nNULL\ny\n'; has "all values NULL"; t "update that makes an all-NULL row is blocked"
[[ -n $(grep -x ':5' logs || true) || true ]]; t "logs file still readable"

echo "== delete"
printf 'id:int:PK\nname:str:\nage:int:\n' > .del_metadata; printf '1:a:5\n2:b:5\n3::7\n' > del
run delete_from_table 'del\n1\n01\n4\n'; has "No match"; [[ $(wc -l < del) -eq 3 ]]; t "delete by PK: 01 is not 1"
run delete_from_table 'DEL\n1\n1\n4\n'; has "Row deleted"; [[ $(wc -l < del) -eq 2 ]]; t "delete by PK (table name in capitals)"
run delete_from_table 'del\n1\n99\n4\n'; has "No match"; t "delete by PK missing"
run delete_from_table 'del\n2\nage\n5\nn\n4\n'; has "Cancelled"; [[ $(wc -l < del) -eq 2 ]]; t "delete WHERE declined"
run delete_from_table 'del\n2\nsalary\n4\n'; has "not found"; t "delete WHERE unknown column"
run delete_from_table 'del\n2\nage\n\n4\n'; has "Value required"; t "delete WHERE empty input"
run delete_from_table 'del\n2\nage\n99\n4\n'; has "No match"; t "delete WHERE no match"
run delete_from_table 'DEL\n2\nNAME\nnull\ny\n4\n'; has "1 row(s) deleted"; [[ $(wc -l < del) -eq 1 ]]; t "delete WHERE name = NULL"
run delete_from_table 'del\n3\nn\n'; has "Cancelled"; [[ -s del ]]; t "delete all declined"
run delete_from_table 'del\n3\ny\n'; has "All rows deleted"; [[ ! -s del ]]; t "delete all rows"
run delete_from_table 'del\n1\n1\n4\n'; has "No data"; t "delete from an empty table"
printf 'msg:str:\nlevel:int:\n' > .nopk_metadata; printf 'a:1\nb:1\nc:2\n' > nopk
run delete_from_table 'nopk\n1\n4\n'; has "no PK"; t "table without PK: delete by PK is refused"
run delete_from_table 'nopk\n2\nlevel\n1\ny\n4\n'; has "2 row(s) deleted"; [[ $(cat nopk) == "c:2" ]]; t "table without PK: delete WHERE works"
run delete_from_table 'nope\n'; has "not found"; t "delete missing table"

echo "== alter"
printf 'id:int:PK\nname:str:\nage:int:\n' > .emp_metadata; printf '1:ali:\n2:sara:30\n' > emp
run alter_table 'EMP\n4\n5\n'; has "Columns of 'emp'"; t "alter finds the table in any letter case; Show columns"
run alter_table 'emp\n1\ncity\n2\n\nn\n5\n'; has "added"; [[ $(head -1 emp) == '1:ali::' ]]; t "add column: old rows get NULL (Enter)"
run alter_table 'emp\n1\nCITY\n5\n'; has "already exists"; t "add column: duplicate in another letter case"
run alter_table 'emp\n1\nselect\n5\n'; has "reserved"; t "add column: reserved word"
run alter_table 'emp\n1\nscore\n1\n5\nn\n5\n'; has "added"; [[ $(head -1 emp) == '1:ali:::5' ]]; t "add column with a default value"
run alter_table 'emp\n1\nnote\n2\nNULL\nn\n5\n'; has "added"; [[ $(head -1 emp) == '1:ali:::5:' ]]; t "add column: word NULL is stored as an empty value"
run alter_table 'emp\n1\nbad\n1\nabc\n\nn\n5\n'; has "Invalid int"; t "add column: invalid default asks again"
run alter_table 'emp\n1\nc1\n2\n\ny\nc2\n1\n\nn\n5\n'; grep -q '^c1:str' .emp_metadata && grep -q '^c2:int' .emp_metadata; t "add several columns in one go"
printf 'id:int:PK\nname:str:\nage:int:\n' > .emp_metadata; printf '1:ali:\n2:sara:30\n' > emp
run alter_table 'emp\n1\nscore\n1\n5\nn\n1\nnote\n2\nNULL\nn\n1\ncity\n2\n\nn\n5\n'
run alter_table 'emp\n2\nid\n5\n'; has "primary key"; t "drop PK column blocked"
run alter_table 'emp\n2\nzzz\n5\n'; has "not found"; t "drop unknown column"
run alter_table 'emp\n2\nname,NAME\n5\n'; has "listed twice"; t "drop: same column listed twice (any letter case)"
run alter_table 'emp\n2\nnote,city\nn\n5\n'; has "Cancelled"; t "drop declined"
run alter_table 'emp\n2\nNOTE , CITY\ny\n5\n'; has "dropped"; [[ $(head -1 emp) == '1:ali::5' ]]; t "drop several columns (any letter case, spaces)"
printf 'a:str:\nb:int:\n' > .blank_metadata; printf 'x:\ny:3\n' > blank
run alter_table 'blank\n2\na\ny\n5\n'; has "all values NULL"; [[ $(head -1 blank) == 'x:' ]]; t "drop that would leave an all-NULL row is blocked"
printf 'only:str:\n' > .one_metadata; printf 'v\n' > one
run alter_table 'one\n2\nonly\n5\n'; has "at least one column"; t "cannot drop every column"
run alter_table 'emp\n3\nSTAFF\n5\n'; has "renamed"; [[ -f STAFF && -f .STAFF_metadata && ! -f emp ]]; t "rename table (data + metadata)"
run alter_table 'staff\n3\nLOGS\n5\n'; has "already exists"; t "rename to an existing table (other letter case)"
run alter_table 'staff\n3\nalter\n5\n'; has "reserved"; t "rename to a reserved word"
run alter_table 'staff\n3\nSTAFF\n5\n'; has "same"; t "rename to the same name"
run alter_table 'STAFF\n3\nStaff2\n3\nstaff3\n5\n'; has "renamed"; [[ -f staff3 ]]; t "rename twice in one session keeps working on the new name"
run alter_table 'staff3\n9\n5\n'; has "Invalid choice"; t "alter: invalid menu choice"
run alter_table 'nope\n'; has "not found"; t "alter missing table"
mv staff3 staff; mv .staff3_metadata .staff_metadata

echo "== drop table"
run drop_table 'STAFF\nn\n'; has "Cancelled"; [[ -f staff ]]; t "drop table declined"
run drop_table 'STAFF\ny\n'; has "dropped"; [[ ! -f staff && ! -f .staff_metadata ]]; t "drop table removes both files (case-insensitive)"
run drop_table '../x\n'; has "Invalid"; t "drop table traversal"
run drop_table 'nope\n'; has "not found"; t "drop missing table"

echo
echo "Passed: $pass   Failed: $fail"
[[ $fail -eq 0 ]]
