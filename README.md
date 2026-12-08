# Sistema de Mantenimiento Industrial (NEXO)

Proyecto web (Django + SQL Server) para registrar ordenes de mantenimiento, asignar tecnicos, registrar intervenciones, controlar consumo de repuestos y consultar historial/reportes.

## Contenido del repo

- `app/` aplicacion web Django
- `sql/proyecto_completo.sql` script completo para crear la base de datos
- `sql/reiniciar_datos_prueba.sql` script para dejar datos de demostracion
- `Documentacion_Tecnica_Sistema_Mantenimiento.docx` documentacion del proyecto
- `CREDENCIALES.txt` cuentas de demostracion

## Requisitos (otra computadora)

1. Windows con **SQL Server** (Express o superior) y **SQL Server Management Studio (SSMS)**.
2. **ODBC Driver 18 for SQL Server** instalado.
3. **Python 3.10+** (recomendado 3.11/3.12).
4. Git (para clonar el repo).

## Instalacion y ejecucion local (localhost)

### 1. Clonar el repositorio

```powershell
git clone <URL_DEL_REPO>
cd <CARPETA_DEL_REPO>
```

### 2. Crear la base de datos

1. Abrir SSMS y conectarse a tu instancia local de SQL Server.
2. Ejecutar el script: `sql/proyecto_completo.sql` (F5).
3. (Opcional) Ejecutar `sql/reiniciar_datos_prueba.sql` para dejar datos limpios de demo.

Esto crea la base `ProyectoGestionBasesDeDatos` con tablas, procedimientos, triggers, vistas, roles y datos iniciales.

### 3. Configurar la conexion de la app

Editar `app/mantenimiento/settings_local.py` y ajustar la instancia de SQL Server de tu equipo:

```python
DATABASES = {
    'default': {
        'ENGINE': 'mssql',
        'NAME': 'ProyectoGestionBasesDeDatos',
        'HOST': r'localhost\SQLEXPRESS01',  # cambia por tu instancia
        'PORT': '',
        'OPTIONS': {
            'driver': 'ODBC Driver 18 for SQL Server',
            'extra_params': 'Trusted_Connection=yes;TrustServerCertificate=yes',
        },
    }
}
```

Ejemplos de `HOST`:
- `localhost\\SQLEXPRESS`
- `localhost\\SQLEXPRESS01`
- `localhost` (instancia por defecto)

> Nota: la conexion usa autenticacion de Windows (`Trusted_Connection=yes`). Tu usuario de Windows debe tener acceso a SQL Server.

### 4. Crear entorno Python e instalar dependencias

Desde la carpeta `app/`:

```powershell
cd app
python -m venv .venv
.\.venv\Scripts\pip install -r requirements.txt
```

### 5. Inicializar usuarios de la aplicacion (contrasenas)

Este paso actualiza los hashes de contrasena de los usuarios de demo en la BD:

```powershell
$env:DJANGO_SETTINGS_MODULE='mantenimiento.settings_local'
.\.venv\Scripts\python.exe inicializar_usuarios.py
```

### 6. Ejecutar el servidor local

Opcion A (script):

```powershell
powershell -ExecutionPolicy Bypass -File .\INICIAR_LOCAL.ps1
```

Opcion B (manual):

```powershell
$env:DJANGO_SETTINGS_MODULE='mantenimiento.settings_local'
.\.venv\Scripts\python.exe manage.py check
.\.venv\Scripts\python.exe manage.py runserver 127.0.0.1:8000
```

Abrir en el navegador: http://127.0.0.1:8000/login/

## Cuentas de demostracion

Ver `CREDENCIALES.txt`.

- `cmendoza@empresa.com` (Administrador)
- `supervisor@empresa.com` (Supervisor)
- `juan@empresa.com` (Tecnico)
- `dante@empresa.com` (Tecnico)

## Como funciona la app con SQL

La aplicacion web no ejecuta el archivo `.sql` directamente. Los scripts `.sql` se ejecutan en SSMS para crear/configurar la base de datos.

En tiempo de ejecucion, Django se conecta a SQL Server y:
- ejecuta procedimientos almacenados para operaciones de negocio (`prd_AbrirOrden`, `prd_AsignarTecnico`, `prd_RegistrarIntervencion`, `prd_ReporteFallasArea`, `prd_HistorialEquipo`, `prd_LeerNotas`)
- consulta vistas para tablero/historial (`v_TableroOrdenes`, `v_MisOrdenes`, `v_HistorialEquipos`)

Las reglas importantes (transaccion, validaciones, stock, error 50013, auditoria, cifrado) estan en SQL Server.

## Notas

- `settings_local.py` es la configuracion recomendada para correr en local con Windows Authentication.
- Si tu instancia SQL tiene otro nombre, solo cambia `HOST` en `settings_local.py`.
- Para una demo limpia, ejecuta `sql/reiniciar_datos_prueba.sql` en SSMS.
