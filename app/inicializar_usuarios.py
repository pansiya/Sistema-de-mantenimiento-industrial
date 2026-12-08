"""Con este script genero e inserto en dbo.Usuarios los hashes de contrase?a compatibles con Django.

Lo ejecuto una sola vez despu?s de crear la base:
    python inicializar_usuarios.py
"""
import os

os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'mantenimiento.settings')

import django  # noqa: E402

django.setup()

from django.contrib.auth.hashers import make_password  # noqa: E402
from django.db import connection  # noqa: E402

# Defino una cuenta por rol y una cuenta por cada t?cnico.
CLAVES = {
    1: 'Admin123',        # cmendoza@empresa.com  (Administrador)
    2: 'Supervisor123',   # supervisor@empresa.com (Supervisor)
    3: 'Tecnico123',      # dante@empresa.com     (Tecnico: Dante Said, IdTecnico 2)
    4: 'Tecnico123',      # juan@empresa.com      (Tecnico: Juan Antonio, IdTecnico 1)
}

with connection.cursor() as cursor:
    for id_usuario, clave in CLAVES.items():
        cursor.execute(
            'UPDATE dbo.Usuarios SET PasswordHash = %s WHERE IdUsuario = %s',
            [make_password(clave), id_usuario],
        )

print('Contrase?as actualizadas correctamente en dbo.Usuarios.')
