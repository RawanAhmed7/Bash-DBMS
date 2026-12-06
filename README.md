# Bash DBMS

A lightweight database management system written entirely in Bash. Databases are directories, tables are plain text files, and every operation is implemented with standard command-line tools (`awk`, `sed`, `cut`, `grep`). The system can be used from an interactive terminal menu or from a graphical interface built with Zenity.

## Table of Contents

- [Features](#features)
- [Requirements](#requirements)
- [Getting Started](#getting-started)
- [Usage](#usage)
- [Data Rules](#data-rules)
- [Storage Format](#storage-format)
- [Project Structure](#project-structure)
- [Testing](#testing)

## Features

**Database operations**

- Create, list, connect to, and drop databases

**Table operations**

- Create a table with named columns, data types, and an optional primary key
- List and drop tables
- Insert rows with type checking and primary key uniqueness
- Select all rows, a row by primary key, selected columns, or rows matching a condition
- Update rows with `SET column = value WHERE column = value`
- Delete rows by condition
- Alter a table: add a column, drop a column, or rename the table

**General**

- `NULL` support (press Enter or type `null`)
- Case-insensitive database, table, and column names
- Confirmation before every destructive action
- Terminal interface (`main.sh`) and graphical interface (`gui.sh`)

## Requirements

| Tool | Used for | Required for |
|------|----------|--------------|
| Bash 4+ | Running the project | Everything |
| awk, sed, cut, grep | Data processing | Everything |
| column (util-linux) | Table formatting | Terminal interface |
| Zenity | Dialog windows | Graphical interface |
| Perl | Loading the scripts into the GUI | Graphical interface |


Installation on Red Hat Enterprise Linux

```bash
sudo dnf install zenity perl util-linux
```

On older releases that do not provide `dnf`, use `yum` instead:

```bash
sudo yum install zenity perl util-linux
```

The graphical interface needs a desktop session. When connecting over SSH, enable X11 forwarding with `ssh -X user@host`, or use the terminal interface instead.

## Getting Started

```bash
git clone https://github.com/<your-username>/Bash-DBMS.git
cd Bash-DBMS
chmod +x main.sh gui.sh
```

Run the terminal interface:

```bash
./main.sh
```

Run the graphical interface:

```bash
./gui.sh
```

Both interfaces use the same scripts and the same `databases/` directory, so data created in one is available in the other.

## Usage

### Main menu

| Option | Description |
|--------|-------------|
| Create Database | Creates a new database |
| List Databases | Shows all existing databases |
| Connect To Database | Opens the table menu for a database |
| Drop Database | Deletes a database and all its tables, after confirmation |
| Exit | Closes the program |

### Table menu

| Option | Description |
|--------|-------------|
| Create Table | Defines the table name, columns, data types, and primary key |
| List Tables | Shows all tables in the connected database |
| Drop Table | Deletes a table, after confirmation |
| Insert into Table | Adds a row, validating every value |
| Select From Table | Displays rows (see below) |
| Delete From Table | Removes rows matching a condition, after confirmation |
| Update Table | Changes a column value for rows matching a condition |
| Alter Table | Adds a column, drops a column, rename the database, or renames the table |
| Back | Returns to the main menu |

### Select modes

- All rows
- By primary key
- Some columns (comma separated, for example `name,age`)
- Where column = value (use `NULL` to find empty values)

## Data Rules

**Names** (databases, tables, and columns)

- Letters, digits, and underscore only; must not start with a digit
- Maximum length of 64 characters
- Not case sensitive: `School` and `school` refer to the same object
- Reserved words such as `select`, `table`, `drop`, `int`, and `str` are not allowed

**Data types**

| Type | Accepted values |
|------|-----------------|
| `int` | `0`, or an optional minus sign followed by digits with no leading zeros, for example `42`, `-7` or `0`. Values like `01` or `-0` are rejected |
| `float` | An integer part (same rule as `int`, no leading zeros) with an optional fractional part after a dot, for example `3.14`, `-0.5` or `10`. Values like `.5`, `5.` or `01.5` are rejected |
| `str` | Starts with a letter or digit; may contain letters, digits, spaces, `_`, `.`, `@`, and `-` |

**Keys and NULL values**

- A table has at most one primary key. It is optional, and it can never be `NULL` or duplicated.
- Primary key values are compared as text, so `01` and `1` are different values.
- A row cannot consist only of `NULL` values.
- A column cannot be dropped if it is the primary key or the only column of the table.

## Storage Format

```
databases/
  school/                   one directory per database
    students                one file per table, one row per line
    .students_metadata      one line per column: name:type:PK
```

Example of a table file, where an empty field represents `NULL`:

```
1:Ali:30
2:Sara:
```

Example of the matching metadata file:

```
id:int:PK
name:str:
age:int:
```

## Project Structure

```
Bash-DBMS/
  main.sh                   terminal main menu
  gui.sh                    graphical interface (Zenity)
  db_menu.sh                table menu shown after connecting to a database
  lib/
    validate.sh             name and type validation, shared helper functions
  operations/
    create_db.sh            list_dbs.sh      connect_db.sh      drop_db.sh
    create_table.sh         list_tables.sh   drop_table.sh      alter_table.sh
    insert_into_table.sh    select_table.sh  update_table.sh    delete_from_table.sh
  tests/
    run_tests.sh            automated test suite
    test_cases.md   written test cases
```

The graphical interface does not duplicate any logic. It loads the same scripts as the terminal version and replaces the terminal prompts, menus, and table output with Zenity dialogs.

## Testing

Run the automated test suite from the project root:

```bash
bash tests/run_tests.sh
```

The suite creates a temporary database directory, so it never touches your real data. It reports the number of passed and failed checks at the end.
