#!/bin/bash

FILES=4*.pm
for f in $FILES 
do
    echo "File=$f"
# backup
    if [ -f ${f}.bak ]; then
        echo "bak file ${f}.bak already exists, delete and ensure correct files are used before starting this script"
        echo "########################"
        ls 4*.bak
        echo "########################"
        echo "current Ids in pm files are"
        grep -e "^#.*Id:" *.pm
        exit 1
    fi
    echo "write backup of ${f} to ${f}.bak"
    cp ${f} ${f}.bak
    txt=$(ls -l -G --time-style +"%Y-%m-%d %H:%M:%S" $f |awk '{print "# $Id: "$7 " " $4 " " $5 " " $6 "Z " $3 " $"}')
    echo "processing $txt with sed..."
    echo "sed -i '/^.*Id: .* /c\\${txt}' ${f}"
    sed -i "/^.*Id: .* /c\\${txt}" ${f}
#    echo "sed result = ${result}"
done

exit 0

ls -l -G --time-style +"%Y-%m-%d %H:%M:%S" 4*.pm |awk '{print "# $Id: "$7 " " $4 " " $5 " " $6 "Z " $3 " $"}'
sed -i "/^.*Id: .* /c\NEW TEXT" filename

