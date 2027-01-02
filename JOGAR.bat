@echo off
cd /d "%~dp0" 2>nul
if not exist "novo\pronto.txt" goto abre
echo Atualizando o tabuleiro, um instante...
xcopy "novo\*" "jogo\" /e /y /q /h >nul || goto abre
rd /s /q "novo"
del "jogo\pronto.txt" >nul 2>nul
:abre
cd jogo 2>nul
if not exist "project.godot" goto falta
if exist "Tabuleiro.exe" goto tem
if not exist "Tabuleiro.p1" goto falta
if not exist "Tabuleiro.p2" goto falta
if not exist "Tabuleiro.p3" goto falta
if not exist "Tabuleiro.p4" goto falta
echo Preparando o tabuleiro pela primeira vez, um instante...
copy /b "Tabuleiro.p1"+"Tabuleiro.p2"+"Tabuleiro.p3"+"Tabuleiro.p4" "Tabuleiro.tmp" >nul || goto falta
ren "Tabuleiro.tmp" "Tabuleiro.exe"
del "Tabuleiro.p1" "Tabuleiro.p2" "Tabuleiro.p3" "Tabuleiro.p4" >nul 2>nul
:tem
if not exist "Tabuleiro.exe" goto falta
if not exist "..\dados\config.json" goto primeira
findstr /c:""economico": true" "..\dados\config.json" >nul && goto leve
start "" "Tabuleiro.exe" --path .
exit /b
:primeira
start "" "Tabuleiro.exe" --path . --rendering-method gl_compatibility -- primeira economico
exit /b
:leve
start "" "Tabuleiro.exe" --path . --rendering-method gl_compatibility -- economico
exit /b
:falta
echo.
echo   Falta extrair a pasta.
echo   Clique com o botao direito no arquivo .zip, escolha "Extrair tudo" e abra JOGAR de novo.
echo.
pause
