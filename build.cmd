@echo off
setlocal
cd /d "%~dp0"
set "VSWHERE=%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe"
if not exist "%VSWHERE%" exit /b 1
for /f "usebackq tokens=*" %%I in (`"%VSWHERE%" -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath`) do set "VSROOT=%%I"
if not defined VSROOT exit /b 1
call "%VSROOT%\VC\Auxiliary\Build\vcvars64.bat" || exit /b 1
set "CSC=%windir%\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
for %%D in (build\bin\palmshift\photos build\bin\plugins\Palmshift\locales build\bin\scripts\palmshift build\tests build\obj) do if not exist %%D mkdir %%D
"%CSC%" /nologo /out:build\obj\IconBuilder.exe tools\Icon.cs || exit /b 1
build\obj\IconBuilder.exe build\bin\scripts\palmshift\icon.png || exit /b 1
cl /nologo /std:c++17 /EHsc /O2 /MT /LD /Fobuild\obj\Plugin.obj src\plugin\Plugin.cpp /link /OUT:build\bin\plugins\palmshift.asi /IMPLIB:build\obj\plugin.lib || exit /b 1
copy /y src\scripts\palmshift.luau build\bin\scripts\ >nul || exit /b 1
"%CSC%" /nologo /target:winexe /codepage:65001 /r:System.Web.Extensions.dll /resource:locales\en-US.json,Palmshift.English /out:build\bin\plugins\Palmshift\Palmshift.exe src\app\*.cs || exit /b 1
cl /nologo /std:c++17 /EHsc /MT /Isrc\plugin /Fobuild\obj\TestPlugin.obj /Febuild\tests\TestPlugin.exe tests\TestPlugin.cpp || exit /b 1
build\tests\TestPlugin.exe "%CD%\build\bin" || exit /b 1
"%CSC%" /nologo /define:TESTS /codepage:65001 /r:System.Web.Extensions.dll /resource:locales\en-US.json,Palmshift.English /out:build\tests\AppTests.exe src\app\*.cs tests\AppTests.cs || exit /b 1
if not exist build\tests\locales mkdir build\tests\locales
copy /y locales\*.json build\bin\plugins\Palmshift\locales\ >nul || exit /b 1
copy /y locales\*.json build\tests\locales\ >nul || exit /b 1
copy /y assets\photos\*.jpg build\bin\palmshift\photos\ >nul || exit /b 1
copy /y assets\photos\*.png build\bin\palmshift\photos\ >nul || exit /b 1
pushd build\tests
AppTests.exe test || exit /b 1
popd
echo PASS catalog, filters, favorites and garage
exit /b 0
