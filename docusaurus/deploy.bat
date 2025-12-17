@echo off
setlocal enabledelayedexpansion

REM Build the Docusaurus site
REM Note: This assumes Node.js and npm are installed
call npm run build

REM Get the current branch
for /f %%i in ('git branch --show-current') do set CURRENT_BRANCH=%%i

REM Switch to the gh-pages branch
git checkout gh-pages

REM Remove all files in the current directory except .git
del /q *.* 2>nul
for /d %%x in (*) do if /i not "%%x"==".git" rd /s /q "%%x"

REM Copy the built site from the build directory
xcopy build\* . /E /H /Y

REM Commit the changes
git add .
git commit -m "Deploy website - %date% - %time%"

REM Push to GitHub
git push origin gh-pages

REM Return to the previous branch
git checkout !CURRENT_BRANCH!

echo Deployment complete.
pause