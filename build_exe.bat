@echo off
setlocal enabledelayedexpansion
cd /d "%~dp0"

REM ============================================
REM build_exe.bat - Generar .exe nativo Windows
REM con streamlit-desktop-app + PyInstaller
REM Version 3.2 - CRLF y rutas absolutas del script
REM ============================================
REM
REM USO:
REM   .\build_exe.bat  (o doble click)
REM
REM REQUISITOS:
REM   - Windows 10+ (para WebView2 nativo)
REM   - Python 3.12 o superior
REM   - Ejecutar desde la raiz del proyecto
REM     (junto a src/tda/, requirements.txt)
REM
REM SALIDA:
REM   dist\EstructuraTopologica.exe
REM ============================================

set PYTHON_VERSION=3.12
set VENV_DIR=build_venv
set APP_SCRIPT=src\tda\app\plataforma_tda_simp.py
set APP_NAME=EstructuraTopologica
set REQUIREMENTS=requirements.txt

echo.
echo ============================================================
echo  GENERADOR DE EJECUTABLE - ESTRUCTURA TOPOLOGICA
echo ============================================================
echo.
echo  App:      %APP_NAME%
echo  Script:   %APP_SCRIPT%
echo  Salida:   dist\%APP_NAME%.exe
echo.

REM  1. Verificar/Instalar uv 
echo === [1/7] Verificando Gestor de Paquetes (uv) ===

where uv 2>nul
if %errorlevel% equ 0 (
    echo [INFO] uv detectado.
) else (
    echo [INFO] uv no detectado. Instalando uv via PowerShell...
    powershell -ExecutionPolicy ByPass -Command "irm https://astral.sh/uv/install.ps1 | iex"
    set "PATH=%PATH%;%USERPROFILE%\.cargo\bin"
    if %errorlevel% neq 0 (
        echo [ERROR] No se pudo instalar uv automaticamente.
        echo   Instalalo manualmente desde: https://astral.sh/uv
        pause
        exit /b 1
    )
)
echo.

REM  2. Verificar archivos del proyecto 
echo === [2/7] Verificando archivos del proyecto ===
echo  Directorio: %CD%

if not exist "%APP_SCRIPT%" (
    echo [ERROR] No se encuentra %APP_SCRIPT%
    echo   Ejecuta este script desde la raiz del proyecto.
    pause
    exit /b 1
)
if not exist "%REQUIREMENTS%" (
    echo [ERROR] No se encuentra %REQUIREMENTS%
    pause
    exit /b 1
)
if not exist "src\tda\analysis\estados.py" (
    echo [ERROR] Falta src\tda\analysis\estados.py - vocabulario de estados.
    pause
    exit /b 1
)
if not exist "src\tda\visualization\leyendas.py" (
    echo [ERROR] Falta src\tda\visualization\leyendas.py - leyendas de figuras.
    pause
    exit /b 1
)
if not exist "src\tda\app\pages\1_H.E.1_Robustez_TDA_vs_Euclidianos.py" (
    echo [ERROR] Falta la pagina H.E.1 en src\tda\app\pages.
    pause
    exit /b 1
)
if not exist "src\tda\app\pages\2_H.E.2_Optimizacion_SIMP_Metrica_Compuesta.py" (
    echo [ERROR] Falta la pagina H.E.2 en src\tda\app\pages.
    pause
    exit /b 1
)
if not exist "src\tda\app\pages\3_H.G._Hipotesis_General.py" (
    echo [ERROR] Falta la pagina H.G. en src\tda\app\pages.
    pause
    exit /b 1
)
if not exist "src\img\logoUAGRM.png" (
    echo [ERROR] Falta src\img\logoUAGRM.png.
    pause
    exit /b 1
)
if not exist "src\img\Logo-UPI.png" (
    echo [ERROR] Falta src\img\Logo-UPI.png.
    pause
    exit /b 1
)
if not exist "data\validacion_HE2_corregida.csv" (
    echo [ERROR] Falta data\validacion_HE2_corregida.csv.
    pause
    exit /b 1
)
echo  OK - Archivos del proyecto encontrados
echo.

REM  3. Crear entorno virtual con uv 
echo === [3/7] Creando entorno virtual con Python %PYTHON_VERSION% ===

if exist "%VENV_DIR%" (
    echo  Eliminando entorno de construccion previo...
    rmdir /s /q "%VENV_DIR%"
)
echo  Creando nuevo entorno virtual con uv...
uv python install %PYTHON_VERSION%
uv venv %VENV_DIR% --python %PYTHON_VERSION%
if %errorlevel% neq 0 (
    echo [ERROR] No se pudo crear el entorno virtual con uv.
    pause
    exit /b 1
)
echo  OK - Entorno creado en %VENV_DIR%\
echo.

set VENV_PYTHON=%VENV_DIR%\Scripts\python.exe
set VENV_STREAMLIT=%VENV_DIR%\Scripts\streamlit.exe

REM  4. Instalar dependencias con uv 
echo === [4/7] Instalando dependencias ===
echo  Sincronizando paquetes...
echo.

REM 4a. Dependencias base
echo  [4a] Instalando dependencias base...
uv pip install -r %REQUIREMENTS% --python %VENV_PYTHON%
if %errorlevel% neq 0 (
    echo [ERROR] Fallo la instalacion de dependencias base con uv.
    pause
    exit /b 1
)

REM 4b. ripser sin persim
echo  [4b] Instalando ripser (sin dependencias)...
uv pip install "ripser==0.6.15" --no-deps --python %VENV_PYTHON%
if %errorlevel% neq 0 (
    echo [ERROR] No se pudo instalar ripser.
    pause
    exit /b 1
)

REM 4c. Paquete local
echo  [4c] Instalando paquete local en modo editable...
uv pip install -e . --python %VENV_PYTHON%
if !errorlevel! neq 0 (
    echo [WARN] No se pudo instalar el paquete local, continuando...
)

REM 4d. streamlit-desktop-app
echo  [4d] Instalando streamlit-desktop-app...
uv pip install streamlit-desktop-app --python %VENV_PYTHON%
if %errorlevel% neq 0 (
    echo [ERROR] No se pudo instalar streamlit-desktop-app.
    pause
    exit /b 1
)

REM 4d.5. Instalar Pillow para generar el icono .ico
echo  [4d.5] Instalando Pillow...
uv pip install Pillow --python %VENV_PYTHON%
if %errorlevel% neq 0 (
    echo [WARN] No se pudo instalar Pillow, el icono podria no generarse.
)

REM 4e. Generar icono .ico desde OTopologica.jpg
echo  [4e] Generando icono...
if exist "OTopologica.jpg" (
    %VENV_PYTHON% -c "from PIL import Image; img = Image.open('OTopologica.jpg'); img.save('OTopologica.ico', format='ICO', sizes=[(16,16),(32,32),(48,48),(64,64),(128,128),(256,256)])"
    if !errorlevel! equ 0 (
        echo   OK - Icono generado: OTopologica.ico
    ) else (
        echo   [WARN] No se pudo generar el icono, continuando sin el...
    )
) else (
    echo   [WARN] No se encuentra OTopologica.jpg, se usara el icono por defecto
)

echo  OK - Dependencias instaladas
echo.

REM  5. Buildear .exe 
echo === [5/7] Construyendo %APP_NAME%.exe ===
echo  Esto puede tomar varios minutos...
echo.

REM Verificar que streamlit-desktop-app esta instalado
if not exist "%VENV_DIR%\Scripts\streamlit-desktop-app.exe" (
    echo [ERROR] streamlit-desktop-app.exe no encontrado en el entorno virtual.
    echo   Esto puede ocurrir si uv instalo paquetes en el Python del sistema.
    echo   Verificando paquetes instalados...
    %VENV_PYTHON% -m pip list | findstr "streamlit-desktop"
    pause
    exit /b 1
)

REM Obtener ruta de mpl-data de matplotlib para empaquetarlo
echo  [5a] Detectando matplotlib...
%VENV_PYTHON% -c "import matplotlib; import os; print(os.path.dirname(matplotlib.matplotlib_fname()))" > nul 2>&1
if !errorlevel! neq 0 (
    echo [ERROR] matplotlib no esta instalado en el entorno virtual.
    echo   Esto no deberia ocurrir - revisa requirements.txt.
    pause
    exit /b 1
)
for /f "delims=" %%i in ('%VENV_PYTHON% -c "import matplotlib; import os; print(os.path.dirname(matplotlib.matplotlib_fname()))"') do set MPL_DATA_PATH=%%i
echo   mpl-data: !MPL_DATA_PATH!

REM Agregar --icon solo si el .ico fue generado
set ICON_OPT=
if exist "OTopologica.ico" (
    set ICON_OPT=--icon OTopologica.ico
)

%VENV_DIR%\Scripts\streamlit-desktop-app build %APP_SCRIPT% --name %APP_NAME% --pyinstaller-options --onefile !ICON_OPT! --noconfirm --collect-all matplotlib.backends --collect-all streamlit --collect-all plotly --collect-data matplotlib --copy-metadata streamlit --hidden-import matplotlib.backends.backend_pdf --hidden-import matplotlib.backends.backend_agg --hidden-import matplotlib.font_manager --hidden-import ripser --hidden-import gudhi --hidden-import gudhi.rips_complex --hidden-import gudhi.simplex_tree --hidden-import numpy.f2py --hidden-import sklearn.cluster --hidden-import sklearn.metrics --hidden-import sklearn.decomposition --hidden-import scipy.sparse --hidden-import scipy.sparse.linalg --hidden-import scipy.spatial.distance --hidden-import pandas --hidden-import matplotlib.patches --hidden-import io --hidden-import tda.app.download_utils --hidden-import tda.paths --hidden-import tda.app.theme --hidden-import tda.core.topology --hidden-import tda.core.betti2d --hidden-import tda.core.fem --hidden-import tda.analysis.estados --hidden-import tda.analysis.stability --hidden-import tda.analysis.calibracion --hidden-import tda.analysis.estabilidad_dimensional --hidden-import tda.analysis.truncamiento --hidden-import tda.processing.preprocessing --hidden-import tda.processing.sampling --hidden-import tda.simulation.he_protocols --hidden-import tda.simulation.pipeline --hidden-import tda.visualization.figuras --hidden-import tda.visualization.leyendas --hidden-import tda.optimization.metric_simp --hidden-import tda.optimization.beam_optimizer --add-data "!MPL_DATA_PATH!;matplotlib/mpl-data" --add-data "src\tda;tda" --add-data "src\tda\app\pages;pages" --add-data "src\img;img" --add-data "data;data" --paths src

if !errorlevel! neq 0 (
    echo.
    echo [ERROR] Fallo la construccion del ejecutable.
    echo   Revisa los mensajes de error arriba.
    pause
    exit /b 1
)

REM  6. Limpieza de entorno de construccion 
echo.
echo === [6/7] Limpiando entorno de construccion ===
echo  Eliminando %VENV_DIR%...
rmdir /s /q "%VENV_DIR%"
if %errorlevel% equ 0 (
    echo  OK - Entorno temporal eliminado.
) else (
    echo  [WARN] No se pudo eliminar el entorno temporal.
)

REM  7. Mostrar resultado 
echo.
echo ============================================================
echo    BUILD EXITOSO
echo ============================================================
echo.
echo  Ejecutable generado:
echo    %CD%\dist\%APP_NAME%.exe
echo.
echo  Tamanio aproximado: 200-300 MB (un solo archivo)
echo.
echo  NOTAS IMPORTANTES:
echo  - No requiere Python instalado en la PC destino.
echo  - REQUIERE: Microsoft Edge WebView2 Runtime instalado.
echo  - Compatible con Windows 10 y 11.
echo  - El icono se genera automaticamente desde OTopologica.jpg.
echo.

pause
