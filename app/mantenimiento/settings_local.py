# configuracion local de ejecucion.
# cambia HOST por la instancia de SQL Server de tu equipo.

from .settings import *  # noqa: F401,F403

DATABASES = {
    'default': {
        'ENGINE': 'mssql',
        'NAME': 'ProyectoGestionBasesDeDatos',
        'HOST': r'localhost\SQLEXPRESS01',  # ejemplo: localhost\SQLEXPRESS
        'PORT': '',
        'OPTIONS': {
            'driver': 'ODBC Driver 18 for SQL Server',
            'extra_params': 'Trusted_Connection=yes;TrustServerCertificate=yes',
        },
    }
}
