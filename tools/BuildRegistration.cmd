@echo off
setlocal
cd /d "%~dp0.."
for /f "usebackq tokens=*" %%I in (`"%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe" -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath`) do set "VSROOT=%%I"
call "%VSROOT%\VC\Auxiliary\Build\vcvars64.bat" || exit /b 1
if not exist build mkdir build
set FLAGS=/nologo /std:c++17 /EHsc /MT /O2 /W4 /WX /Isrc\native /Ibuild
cl %FLAGS% /LD /Fobuild\Registration.obj /Febuild\PalmshiftInventory.asi src\native\Registration.cpp || exit /b 1
cl %FLAGS% /Fobuild\RegistrationTest.obj /Febuild\RegistrationTest.exe tests\RegistrationTest.cpp || exit /b 1
build\RegistrationTest.exe
