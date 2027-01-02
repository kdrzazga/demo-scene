@echo off
setlocal
set KICKASS=java -jar "%~dp0..\..\..\games\russian-eggs\KickAss.jar"
set REPLACE_PRG=python "%~dp0..\..\..\..\tools\d64-replace-prg.py"
cd /d "%~dp0"
%KICKASS% fireworks.asm -o happynew27-uncrunched.prg || exit /b 1
python crunch.py || exit /b 1
%KICKASS% happynew27.asm -o happynew27-single.prg || exit /b 1
%REPLACE_PRG% happynew27.d64 happynew27-single.prg || exit /b 1
