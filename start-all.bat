
@echo off
setlocal EnableExtensions EnableDelayedExpansion
cd /d "%~dp0"
title SmartOrder - Inicializador

echo.
echo ==================================================
echo             SMARTORDER - INICIALIZACAO
echo ==================================================
echo.

REM ==================================================
REM 1. LOCALIZAR E VALIDAR JDK 21+
REM ==================================================

echo [1/6] Procurando JDK 21 ou superior...

set "CONFIGURED_JAVA_HOME=%JAVA_HOME%"
set "JAVA_HOME="

if defined CONFIGURED_JAVA_HOME (
    call :check_java "%CONFIGURED_JAVA_HOME%"
)

if not defined JAVA_HOME (
    for /f "delims=" %%J in ('where javac.exe 2^>nul') do (
        if not defined JAVA_HOME (
            for %%I in ("%%~dpJ..") do call :check_java "%%~fI"
        )
    )
)

if not defined JAVA_HOME (
    for %%R in (
        "%ProgramFiles%\Eclipse Adoptium"
        "%LOCALAPPDATA%\Programs\Eclipse Adoptium"
        "%ProgramFiles%\Java"
        "%ProgramFiles%\Microsoft"
        "%ProgramFiles%\Amazon Corretto"
        "%ProgramFiles%\Zulu"
    ) do (
        if exist "%%~R" (
            if not defined JAVA_HOME call :check_java "%%~R"
            for /d %%J in ("%%~R\*") do (
                if not defined JAVA_HOME call :check_java "%%~fJ"
            )
        )
    )
)

if not defined JAVA_HOME (
    echo.
    echo ERRO: JDK 21 ou superior nao encontrado.
    echo Instale um JDK 21 ou superior e tente novamente.
    echo.
    pause
    exit /b 1
)

set "PATH=%JAVA_HOME%\bin;%PATH%"

echo JDK encontrado:
echo %JAVA_HOME%
java -version
echo.

REM ==================================================
REM 2. VERIFICAR PYTHON, NODE.JS E POWERSHELL
REM ==================================================

echo [2/6] Verificando ferramentas...

set "PYTHON_CMD="

py -3 --version >nul 2>&1
if not errorlevel 1 (
    set "PYTHON_CMD=py -3"
) else (
    python --version >nul 2>&1
    if not errorlevel 1 set "PYTHON_CMD=python"
)

if not defined PYTHON_CMD (
    echo ERRO: Python 3 nao encontrado.
    echo Instale Python 3 e habilite sua utilizacao no PATH.
    echo.
    pause
    exit /b 1
)

REM Exige Python 3.9 ou superior.
%PYTHON_CMD% -c "import sys; sys.exit(0 if sys.version_info >= (3,9) else 1)"
if errorlevel 1 (
    echo ERRO: Python 3.9 ou superior e necessario.
    echo.
    pause
    exit /b 1
)

node --version >nul 2>&1
if errorlevel 1 (
    echo ERRO: Node.js nao encontrado.
    echo Instale Node.js LTS.
    echo.
    pause
    exit /b 1
)

call npm --version >nul 2>&1
if errorlevel 1 (
    echo ERRO: npm nao encontrado.
    echo.
    pause
    exit /b 1
)

powershell -NoProfile -Command "exit 0" >nul 2>&1
if errorlevel 1 (
    echo ERRO: Windows PowerShell nao encontrado.
    echo.
    pause
    exit /b 1
)

echo Python:
%PYTHON_CMD% --version
echo Node.js:
node --version
echo npm:
call npm --version
echo.

REM ==================================================
REM 3. VALIDAR ESTRUTURA DO PROJETO
REM ==================================================

echo [3/6] Verificando estrutura do projeto...

if not exist "services\inventory-service\run.py" goto :missing_files
if not exist "services\inventory-service\requirements.txt" goto :missing_files

if not exist "services\notification-service\package.json" goto :missing_files

if not exist "services\order-service\pom.xml" goto :missing_files
if not exist "services\order-service\mvnw.cmd" goto :missing_files
if not exist "services\order-service\.mvn\wrapper\maven-wrapper.properties" goto :missing_files

REM Detecta a localizacao do frontend.
if exist "frontend\index.html" (
    set "FRONTEND_DIR=frontend"
) else (
    if exist "index.html" (
        set "FRONTEND_DIR=."
    ) else (
        goto :missing_files
    )
)

echo Frontend encontrado em: %FRONTEND_DIR%
echo Estrutura principal validada.
echo.

REM ==================================================
REM 4. VERIFICAR DISPONIBILIDADE DAS PORTAS
REM ==================================================

echo [4/6] Verificando portas...

set "BUSY_PORTS="

for /f "delims=" %%P in ('powershell -NoProfile -Command "$ports=5000,3001,8081,5500; foreach($p in $ports){try{$l=[Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback,$p);$l.Start();$l.Stop()}catch{Write-Output $p}}" 2^>nul') do (
    set "BUSY_PORTS=!BUSY_PORTS! %%P"
)

if defined BUSY_PORTS (
    echo.
    echo ERRO: as seguintes portas nao estao disponiveis:
    echo !BUSY_PORTS!
    echo.
    echo Feche os processos que utilizam essas portas.
    echo Nenhum servico foi iniciado.
    echo.
    pause
    exit /b 1
)

echo Todas as portas estao disponiveis.
echo.

REM ==================================================
REM 5. PREPARAR DEPENDENCIAS
REM ==================================================

echo [5/6] Preparando dependencias...

REM ---------- INVENTORY SERVICE ----------

echo.
echo Preparando Inventory Service...

pushd "%~dp0services\inventory-service"

if not exist ".venv\Scripts\python.exe" (
    echo Criando ambiente virtual Python...

    %PYTHON_CMD% -m venv .venv

    if errorlevel 1 (
        echo ERRO: falha ao criar ambiente virtual.
        popd
        pause
        exit /b 1
    )
)

echo Verificando dependencias Python...

".venv\Scripts\python.exe" -m pip install -r requirements.txt

if errorlevel 1 (
    echo ERRO: falha ao instalar dependencias Python.
    popd
    pause
    exit /b 1
)

popd

REM ---------- NOTIFICATION SERVICE ----------

echo.
echo Preparando Notification Service...

pushd "%~dp0services\notification-service"

if not exist "node_modules" (
    if exist "package-lock.json" (
        echo Instalando dependencias com npm ci...
        call npm ci
    ) else (
        echo Instalando dependencias com npm install...
        call npm install
    )

    if errorlevel 1 (
        echo ERRO: falha ao instalar dependencias Node.js.
        popd
        pause
        exit /b 1
    )
) else (
    echo Dependencias Node.js ja encontradas.
)

popd

REM ==================================================
REM 6. INICIAR OS QUATRO COMPONENTES
REM ==================================================

echo.
echo [6/6] Iniciando os quatro componentes...
echo.

start "SmartOrder - Inventory" /D "%~dp0services\inventory-service" cmd /k ".venv\Scripts\python.exe run.py"
timeout /t 3 /nobreak >nul

start "SmartOrder - Notification" /D "%~dp0services\notification-service" cmd /k "call npm start"
timeout /t 3 /nobreak >nul

start "SmartOrder - Order" /D "%~dp0services\order-service" cmd /k "call mvnw.cmd spring-boot:run"
timeout /t 3 /nobreak >nul

start "SmartOrder - Frontend" /D "%~dp0%FRONTEND_DIR%" cmd /k "%PYTHON_CMD% -m http.server 5500"

REM ==================================================
REM AGUARDAR FRONTEND E ABRIR NAVEGADOR
REM ==================================================

echo.
echo Aguardando o frontend...
echo Tempo limite: 30 segundos.
echo.

powershell -NoProfile -Command "$url='http://127.0.0.1:5500/';$deadline=(Get-Date).AddSeconds(30);$ok=$false;do{try{$r=Invoke-WebRequest -Uri $url -UseBasicParsing -TimeoutSec 2;if([int]$r.StatusCode -eq 200){$ok=$true}}catch{};if(-not $ok){Start-Sleep -Milliseconds 500}}while(-not $ok -and (Get-Date) -lt $deadline);if($ok){Write-Host 'Frontend: HTTP 200 - DISPONIVEL' -ForegroundColor Green;exit 0}else{Write-Host 'Frontend: NAO RESPONDEU' -ForegroundColor Red;exit 1}"

if not errorlevel 1 (
    start "" "http://localhost:5500"
) else (
    echo.
    echo AVISO: nao foi possivel confirmar o frontend.
    echo O navegador nao sera aberto automaticamente.
)

REM ==================================================
REM VERIFICAR BACKENDS POR HTTP
REM ==================================================

echo.
echo Verificando respostas HTTP dos backends...
echo Tempo limite: 180 segundos.
echo.

powershell -NoProfile -Command "$ports=@(5000,3001,8081);$names=@{5000='Inventory';3001='Notification';8081='Order'};$urls=@{5000='http://127.0.0.1:5000/';3001='http://127.0.0.1:3001/';8081='http://127.0.0.1:8081/'};$status=@{};function Get-HttpStatus([string]$url){try{$r=Invoke-WebRequest -Uri $url -UseBasicParsing -TimeoutSec 3;return [int]$r.StatusCode}catch{if($_.Exception.Response){return [int]$_.Exception.Response.StatusCode};return 0}};$deadline=(Get-Date).AddSeconds(180);do{foreach($p in $ports){if(-not $status.ContainsKey($p) -or $status[$p] -eq 0 -or $status[$p] -ge 500){$status[$p]=Get-HttpStatus $urls[$p]}};$ready=0;foreach($p in $ports){if($status[$p] -ge 200 -and $status[$p] -lt 500){$ready++}};if($ready -lt 3){Start-Sleep -Milliseconds 700}}while($ready -lt 3 -and (Get-Date) -lt $deadline);$failed=0;foreach($p in $ports){$s=$status[$p];if($s -ge 200 -and $s -lt 500){Write-Host ($names[$p]+': HTTP '+$s+' - RESPONDEU') -ForegroundColor Green}else{Write-Host ($names[$p]+': SEM RESPOSTA HTTP - porta '+$p) -ForegroundColor Red;$failed++}};if($failed -eq 0){exit 0}else{exit 1}"

if errorlevel 1 (
    echo.
    echo AVISO: nem todos os backends responderam por HTTP.
    echo Consulte as janelas abertas para identificar os erros.
) else (
    echo.
    echo Todos os backends responderam por HTTP.
)

echo.
echo ==================================================
echo             SMARTORDER - FINALIZADO
echo ==================================================
echo.
echo Frontend: http://localhost:5500
echo Inventory: http://localhost:5000
echo Notification: http://localhost:3001
echo Order: http://localhost:8081
echo.
echo As janelas dos servicos permanecerao abertas.
echo.
pause
exit /b 0

REM ==================================================
REM SUBROTINA: VALIDAR JAVA
REM ==================================================

:check_java

if not exist "%~1\bin\java.exe" exit /b
if not exist "%~1\bin\javac.exe" exit /b

set "JAVA_VERSION="
set "JAVA_MAJOR="

for /f "tokens=3" %%V in ('"%~1\bin\java.exe" -version 2^>^&1') do (
    if not defined JAVA_VERSION set "JAVA_VERSION=%%~V"
)

if not defined JAVA_VERSION exit /b

for /f "tokens=1,2 delims=." %%A in ("%JAVA_VERSION%") do (
    set "JAVA_MAJOR=%%A"
    if "%%A"=="1" set "JAVA_MAJOR=%%B"
)

if not defined JAVA_MAJOR exit /b

if !JAVA_MAJOR! GEQ 21 (
    set "JAVA_HOME=%~1"
)

exit /b

REM ==================================================
REM ARQUIVOS OBRIGATORIOS AUSENTES
REM ==================================================

:missing_files

echo.
echo ERRO: arquivo obrigatorio do projeto nao encontrado.
echo Verifique se o repositorio foi baixado completamente.
echo.
pause
exit /b 1
