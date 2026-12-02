#!/usr/bin/bash
rm -rf ~/Bash-DBMS/databases/testdb
mkdir -p ~/Bash-DBMS/databases/testdb
cd ~/Bash-DBMS/databases/testdb
printf 'id:int:PK\nname:str\nage:int\n' > .students_metadata
printf '1:ahmed:22\n2:mona:25\n3:sara:30\n10:hana:27\n9:mona:40\n' > students
printf 'a:int\nb:str\n' > .nopk_metadata
printf '1:x\n2:y\n' > nopk
: > empty
printf 'id:int:PK\n' > .empty_metadata
echo "testdb reset"
