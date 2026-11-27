#!/bin/bash
ls -l -G --time-style +"%Y-%m-%d %H:%M:%S" 4*.pm |awk '{print "UPD " $4 " " $5 "_" $6 " FHEM/" $7 }'>controls_RFLINK.txt

