# Test Cases

Project: Bash Shell Script DBMS

How to run: `./main.sh`, then follow the menus. For the table operations, a sample table can be created with Create Table (`students`: `id` int PK, `name` str, `age` int).

Sample data used in the Select / Update / Delete tests:

```
1:ahmed:22
2:mona:25
3:sara:30
10:hana:27
9:mona:40
```

> Note: the "Actual" and "Result" columns were recorded from a scripted run of the final code (`main` branch). Before submitting, each of us should re-run the cases by hand and fill in the **Tester** column.

---

## 1. Main Menu / Database operations

| # | Operation | Input | Expected | Actual | Result | Tester |
|---|---|---|---|---|---|---|
| 1.1 | Create Database | `school` | Database created | `Database 'school' created` | Pass | |
| 1.2 | Create Database | `school` again | Rejected, already exists | `Database 'school' already exists` | Pass | |
| 1.3 | Create Database | `School` | Created (names are case sensitive) | Created as a separate database | Pass | |
| 1.4 | Create Database | `my db` (space) | Invalid name | `Invalid name: use letters, digits and _ only...` | Pass | |
| 1.5 | Create Database | `1db` (starts with a digit) | Invalid name | Invalid name message | Pass | |
| 1.6 | Create Database | `../x` | Invalid name, nothing created | Invalid name message | Pass | |
| 1.7 | Create Database | Arabic name | Invalid name | Invalid name message | Pass | |
| 1.8 | List Databases | databases exist | Names are listed | `School`, `school` listed | Pass | |
| 1.9 | List Databases | no databases | Message | `No databases yet` | Pass | |
| 1.10 | Connect To Database | `school` | Table menu opens | Table menu `DB(school)>` shown | Pass | |
| 1.11 | Connect To Database | `nope` | Not found | `Database 'nope' not found` | Pass | |
| 1.12 | Connect To Database | `../school` | Rejected | `Database '../school' not found` | Pass | |
| 1.13 | Drop Database | `nope` | Not found | `Database 'nope' not found` | Pass | |
| 1.14 | Drop Database | `../school` | Rejected, nothing deleted | Rejected | Pass | |
| 1.15 | Drop Database | `school`, answer `n` | Cancelled, database kept | `Drop of 'school' cancelled` | Pass | |
| 1.16 | Drop Database | `school`, answer `y` | Database and its tables deleted | `Database 'school' dropped` | Pass | |
| 1.17 | Any menu | invalid number or text | Message, menu shown again | `Invalid choice` | Pass | |
| 1.18 | Any prompt | Ctrl+D | Exits cleanly, no hang | Exits | Pass | |
| 1.19 | Run from another directory | `cd /tmp && bash <path>/main.sh` | `databases/` is created next to the script | Created next to `main.sh` | Pass | |

## 2. Create Table

| # | Input | Expected | Actual | Result | Tester |
|---|---|---|---|---|---|
| 2.1 | `t1`, 2 columns: `id` int PK, `name` str | Table created, metadata `id:int:PK` and `name:str:` | As expected | Pass | |
| 2.2 | PK chosen on the 2nd column | Only one PK, no more PK questions after it | `name:str:` / `id:int:PK` | Pass | |
| 2.3 | Table with one column | Created | `id:int:PK` | Pass | |
| 2.4 | Number of columns `0`, `-1`, `abc`, `2.5`, `08` | Rejected | `Invalid number` for all | Pass | |
| 2.5 | Table name `my t` (space) | Invalid name, nothing created | Invalid name message | Pass | |
| 2.6 | Table name `../x` | Invalid name | Invalid name message | Pass | |
| 2.7 | Table name that already exists | Rejected | `Table 'students' already exists` | Pass | |
| 2.8 | Duplicate column name | Rejected, asks again | `Duplicate column`, then accepted a new name | Pass | |
| 2.9 | Invalid column name (`bad name`) | Rejected, asks again | Invalid name message, asked again | Pass | |
| 2.10 | Datatype choice `9` | Rejected, asks again | `Invalid choice` | Pass | |
| 2.11 | Answer `maybe` to the PK question | Asks again | `Please answer y or n` | Pass | |
| 2.12 | Answer `n` for every column | No table is created (PK is required) | `A primary key is required. Table creation failed.` | Pass | |
| 2.13 | Ctrl+D at any prompt | Returns to the menu, no hang, no temp file left | Returns, 0 temp files left | Pass | |

## 3. Insert

| # | Input | Expected | Actual | Result | Tester |
|---|---|---|---|---|---|
| 3.1 | Valid values `4`, `omar`, `28` | Row added | `4:omar:28` appended | Pass | |
| 3.2 | First row in an empty table | Row added | Added | Pass | |
| 3.3 | PK that already exists (`1`) | Rejected, asks again | `Primary key already exists` | Pass | |
| 3.4 | PK `01` when `1` exists | Rejected | `Primary key already exists` | Pass | |
| 3.5 | Text in an int column (`abc`) | Rejected, asks again | `Invalid int value` | Pass | |
| 3.6 | Decimal in an int column (`2.5`) | Rejected | `Invalid int value` | Pass | |
| 3.7 | Empty PK | Rejected | `Invalid int value` | Pass | |
| 3.8 | str value containing `:` | Rejected (`:` is the field separator) | `Invalid str value` | Pass | |
| 3.9 | str value with spaces (`ali ahmed`) | Accepted | `63:ali ahmed:20` stored | Pass | |
| 3.10 | Negative int (`-5`) | Accepted | Stored | Pass | |
| 3.11 | PK is not the first column | PK check uses the right column | Duplicate PK rejected, new PK accepted | Pass | |
| 3.12 | Table that does not exist | Not found | `Table 'abc' not found` | Pass | |
| 3.13 | Table name `../secret` or `.students_metadata` | Rejected, nothing written | Invalid name message | Pass | |
| 3.14 | Ctrl+D at any prompt | Returns, no half-written row | Returns, file unchanged | Pass | |

## 4. Select

| # | Option | Input | Expected | Actual | Result | Tester |
|---|---|---|---|---|---|---|
| 4.1 | All rows | | Header and all rows, aligned | Formatted table | Pass | |
| 4.2 | By PK | `2` | Only row 2 | `2 mona 25` | Pass | |
| 4.3 | By PK | `1` | Only row 1 (not `10`) | `1 ahmed 22` | Pass | |
| 4.4 | By PK | `99` | No match | `No match` | Pass | |
| 4.5 | Some columns | `name,age` | Two columns | Two columns | Pass | |
| 4.6 | Some columns | `age,name` | Columns in the order typed | `age` then `name` | Pass | |
| 4.7 | Some columns | `name` | One column | One column | Pass | |
| 4.8 | Some columns | `name , age` (spaces) | Works | Works | Pass | |
| 4.9 | Some columns | `name,xyz` | Error, nothing printed | `Column 'xyz' not found` | Pass | |
| 4.10 | Where column = value | `name` = `mona` | Both mona rows | `2 row(s) found` | Pass | |
| 4.11 | Where column = value | column `xyz` | Error | `Column 'xyz' not found` | Pass | |
| 4.12 | (menu) | empty table | Message | `No data` | Pass | |
| 4.13 | (menu) | table `../secret` | Rejected | Invalid name message | Pass | |

## 5. Update (`WHERE column = value`, then `SET column = value`)

| # | Input | Expected | Actual | Result | Tester |
|---|---|---|---|---|---|
| 5.1 | WHERE `id`=`1`, SET `age`=`23` | Only row 1 changes | `1:ahmed:23` | Pass | |
| 5.2 | WHERE `name`=`mona` (2 rows), SET `age`=`50`, confirm `y` | Both rows change | Both `mona` rows have age 50 | Pass | |
| 5.3 | Same as 5.2, confirm `n` | Nothing changes | `Cancelled`, file unchanged | Pass | |
| 5.4 | SET `age`=`abc` | Rejected | `Invalid value, expected int` | Pass | |
| 5.5 | SET with an empty value | Rejected | `Value cannot be empty` | Pass | |
| 5.6 | SET value containing `:` | Rejected | `Value cannot contain ':'` | Pass | |
| 5.7 | SET `id` to an existing PK | Rejected | `PK already exists` | Pass | |
| 5.8 | SET `id` to `01` when `1` exists | Rejected | `PK already exists` | Pass | |
| 5.9 | SET `id` to a new value (one row) | Accepted | `50:sara:30` | Pass | |
| 5.10 | SET `id` on 2 matching rows | Rejected (would duplicate the PK) | `Cannot set the same PK value on 2 rows` | Pass | |
| 5.11 | WHERE `id`=`1` | Row `10` is not touched | Only row 1 changed | Pass | |
| 5.12 | WHERE value that does not exist | No match | `No match` | Pass | |
| 5.13 | WHERE column that does not exist | Error | `Column not found` | Pass | |
| 5.14 | WHERE value with spaces (`ali ahmed`) | Works | Row updated | Pass | |
| 5.15 | WHERE value `.*` | Treated as text, not regex | `No match` | Pass | |
| 5.16 | Empty table | Message | `No data` | Pass | |
| 5.17 | Table `../secret` | Rejected | Invalid name message | Pass | |
| 5.18 | After any update | No leftover `.tmp` file | None left | Pass | |
| 5.19 | PK is not the first column: change PK to an existing value / a new value | Rejected / accepted | Rejected / accepted | Pass | |

## 6. Delete

| # | Option | Input | Expected | Actual | Result | Tester |
|---|---|---|---|---|---|---|
| 6.1 | Delete row by PK | `2` | Only row 2 deleted | `Row deleted` | Pass | |
| 6.2 | Delete row by PK | `1` | Row 1 deleted, row `10` stays | Only row 1 deleted | Pass | |
| 6.3 | Delete row by PK | `99` | No match | `No match` | Pass | |
| 6.4 | Delete all rows | `y` | Table emptied, table and metadata still exist | `All rows deleted`, file size 0 | Pass | |
| 6.5 | Delete all rows | `n` | Nothing deleted | `Cancelled`, rows kept | Pass | |
| 6.6 | (menu) | empty table | Message | `No data` | Pass | |
| 6.7 | (menu) | table `../secret` | Rejected, nothing deleted | Invalid name message | Pass | |
| 6.8 | Delete row by PK | PK is not the first column | Correct row deleted | Correct row deleted | Pass | |

## 7. Drop Table / List Tables

| # | Operation | Input | Expected | Actual | Result | Tester |
|---|---|---|---|---|---|---|
| 7.1 | Drop Table | `students`, `y` | Table and metadata deleted | `Table dropped`, both files gone | Pass | |
| 7.2 | Drop Table | `students`, `n` | Nothing deleted | `Cancelled` | Pass | |
| 7.3 | Drop Table | table that does not exist | Not found | `Table not found` | Pass | |
| 7.4 | Drop Table | `../secret` | Rejected, the file outside the database is kept | Invalid name message, file kept | Pass | |
| 7.5 | Drop Table | `.students_metadata` | Rejected | Invalid name message | Pass | |
| 7.6 | List Tables | database with tables | Table names listed, metadata files hidden | `empty`, `students` | Pass | |
| 7.7 | List Tables | no tables | Message | `No tables` | Pass | |

## 8. Alter Table

| # | Operation | Input | Expected | Actual | Result | Tester |
|---|---|---|---|---|---|---|
| 8.1 | Add column | `email`, str, value `x` | Column added, old rows get `x` | `Column 'email' (str) added`, every row ends with `:x` | Pass | |
| 8.2 | Add column | `email`, str, Enter at value prompt | Old rows get NULL | Rows end with `:` (empty field) | Pass | |
| 8.3 | Add column | empty table | No value prompt, column added | Column added, metadata `email:str:` | Pass | |
| 8.4 | Add column | `age`, then `AGE` | Rejected (case insensitive), asks again | `Column '...' already exists` for both | Pass | |
| 8.5 | Add column | `bad name`, then `select` | Rejected, asks again | Invalid name message, reserved word message | Pass | |
| 8.6 | Add column | int column, values `abc` and `01` | Rejected, asks again | `Invalid int value` twice, then `7` accepted | Pass | |
| 8.7 | Drop column(s) | `name,age`, confirm `y` | Both removed from metadata and rows | `Column(s) dropped`, only `id` left | Pass | |
| 8.8 | Drop column(s) | `age`, confirm `n` | Nothing changed | `Cancelled`, files unchanged | Pass | |
| 8.9 | Drop column(s) | the PK column `id` | Rejected | `Cannot drop the primary key column 'id'` | Pass | |
| 8.10 | Drop column(s) | `xyz` / `age,age` | Rejected, nothing changed | `Column 'xyz' not found` / `Column 'age' is listed twice` | Pass | |
| 8.11 | Drop column(s) | `name` (middle column) | Values stay aligned with headers | Rows `1:22`, `2:25` ..., metadata `id`, `age` | Pass | |
| 8.12 | Rename table | `students` to `pupils` | Table and metadata renamed, menu continues with the new name | `Table 'students' renamed to 'pupils'` | Pass | |
| 8.13 | Rename table | same name / existing table `OTHER` | Rejected | `The new name is the same...` / `Table 'other' already exists` | Pass | |
