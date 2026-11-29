#!/usr/bin/bash
# File   : lib/validate.sh
# Owner  : A + B (pair programming)
# Purpose: validation helpers used by every script

# A: validate_name <name>          -> return 0 if valid
validate_name() {
  [[ $1 == [a-zA-Z_]*([a-zA-Z0-9_]) ]]
}

# A: validate_type <value> <type>  -> type is int | str
validate_type() {
    echo "TODO: validate_type"
}

# B: pk_exists <table> <pk_col_number> <value>
pk_exists() {
    echo "TODO: pk_exists"
}
