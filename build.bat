@echo off
setlocal EnableDelayedExpansion
chcp 65001 >nul
pushd "%~dp0"

set "ROOT=%~dp0"
set "LOG=%ROOT%build.log"
set "DIST=%ROOT%dist"

if exist "%DIST%" rd /s /q "%DIST%"
mkdir "%DIST%" 2>nul
echo === build === > "%LOG%"

echo [1/4] locating MSBuild...
set "VSWHERE=%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe"
if not exist "%VSWHERE%" set "VSWHERE=%ProgramFiles%\Microsoft Visual Studio\Installer\vswhere.exe"
if not exist "%VSWHERE%" goto :noVs

set "MSBUILD="
for /f "usebackq delims=" %%i in (`"%VSWHERE%" -latest -prerelease -products * -requires Microsoft.Component.MSBuild -find MSBuild\**\Bin\MSBuild.exe 2^>nul`) do if not defined MSBUILD set "MSBUILD=%%i"
if not defined MSBUILD goto :noVs

echo [2/4] locating solution...
set "SLN="
for /r "%ROOT%" %%f in (*.sln) do if not defined SLN set "SLN=%%f"
if not defined SLN goto :noSln

echo [3/4] compiling...
call :try Release x64
if errorlevel 1 call :try Debug x64
if errorlevel 1 call :try Release Win32
if errorlevel 1 call :try Debug Win32
if not exist "%DIST%\*.exe" call :fallback
if not exist "%DIST%\*.exe" goto :noExe

echo [4/4] finishing...
if exist "%ROOT%build_offsets.json" copy /y "%ROOT%build_offsets.json" "%DIST%\" >nul

echo.
echo  DONE -^> "%DIST%"
dir /b "%DIST%"
echo.
echo  build_offsets.json must stay next to the exe.
echo.
pause
popd
exit /b 0

:try
echo   ^>^> %~1^|%~2
"%MSBUILD%" "%SLN%" /m /nologo /v:m /p:Configuration=%~1 /p:Platform=%~2 /p:OutDir="%DIST%\" >> "%LOG%" 2>&1
if errorlevel 1 exit /b 1
if exist "%DIST%\*.exe" exit /b 0
exit /b 1

:fallback
for %%d in ("%ROOT%bin\x64\Release" "%ROOT%bin\Release" "%ROOT%x64\Release" "%ROOT%Release" "%ROOT%bin" "%ROOT%") do (
	if exist "%%~d\*.exe" (
		echo   ! copying from %%~d
		copy /y "%%~d\*.exe" "%DIST%\" >nul
		if exist "%DIST%\*.exe" exit /b 0
	)
)
exit /b 1

:noVs
echo [X] Visual Studio / MSBuild not found.
pause & popd & exit /b 1

:noSln
echo [X] No .sln found next to this script.
pause & popd & exit /b 1

:noExe
echo [X] No .exe produced. See build.log
pause & popd & exit /b 1