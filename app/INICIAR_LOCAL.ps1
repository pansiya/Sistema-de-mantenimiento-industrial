# script de inicio local (portable)
# requisitos: Python 3 + ODBC Driver 18 for SQL Server + SQL Server local

$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $root

# permite sobreescribir el python con una variable de entorno
$python = $env:PYTHON_EXE
if (-not $python) {
    # 1) venv local del repo
    if (Test-Path ".\.venv\Scripts\python.exe") { $python = ".\.venv\Scripts\python.exe" }
    # 2) python del sistema
    elseif (Get-Command python -ErrorAction SilentlyContinue) { $python = "python" }
    elseif (Get-Command py -ErrorAction SilentlyContinue) { $python = "py" }
}

if (-not $python) {
    Write-Host "No se encontro Python. Crea un entorno virtual o instala Python 3." -ForegroundColor Red
    Write-Host "Ejemplo:"
    Write-Host "  python -m venv .venv"
    Write-Host "  .\.venv\Scripts\pip install -r requirements.txt"
    exit 1
}

$env:DJANGO_SETTINGS_MODULE = 'mantenimiento.settings_local'

Write-Host "Verificando proyecto..."
& $python manage.py check

Write-Host ""
Write-Host "Iniciando servidor en http://127.0.0.1:8000/"
& $python manage.py runserver 127.0.0.1:8000
