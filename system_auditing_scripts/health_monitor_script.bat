@echo off
title Enterprise Server Health & Log Monitor

:: Create a timestamped log filename
set LOGFILE=ServerHealth_%DATE:~-4%-%DATE:~4,2%-%DATE:~7,2%.log

echo ============================================== >> %LOGFILE%
echo HEALTH CHECK EXECUTED AT %TIME% ON %DATE% >> %LOGFILE%
echo ============================================== >> %LOGFILE%

echo [1/3] Checking Logical Disk Free Space...
echo --- DISK SPACE --- >> %LOGFILE%
wmic logicaldisk get caption,freespace,size >> %LOGFILE%

echo [2/3] Checking Critical Service Status (DHCP & DNS)...
echo --- CRITICAL SERVICES --- >> %LOGFILE%
sc query Dhcp | findstr "STATE" >> %LOGFILE%
sc query Dnscache | findstr "STATE" >> %LOGFILE%

echo [3/3] Checking Last 5 System Errors from Event Log...
echo --- RECENT SYSTEM ERRORS --- >> %LOGFILE%
wevtutil qe System /c:5 /rd:true /f:text /q:"*[System[(Level=2)]]" >> %LOGFILE%

echo.
echo [+] Health audit complete. Report saved to %LOGFILE%

PAUSE