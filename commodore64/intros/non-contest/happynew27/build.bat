@echo off
setlocal
set KICKASS=java -jar "%~dp0..\xmaskna27\KickAss.jar"
cd /d "%~dp0"
%KICKASS% fireworks.asm -o happynew27-uncrunched.prg || exit /b 1
python crunch.py || exit /b 1
%KICKASS% happynew27.asm -o happynew27-single.prg || exit /b 1
