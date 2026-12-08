"""Backend de autenticacion contra dbo.Usuarios (SQL Server)."""
from django.contrib.auth.backends import BaseBackend
from django.contrib.auth.hashers import check_password
from django.db import connection


class _Pk:
    """Clase minima para que login() pueda tratar el ID como clave primaria."""

    def value_to_string(self, user):
        return str(user.id)

    def to_python(self, value):
        return int(value)


class _Meta:
    pk = _Pk()


class SimpleUser:
    """Usuario autenticado con los datos minimos que necesita la sesion."""

    is_authenticated = True
    is_anonymous = False
    is_staff = False
    is_superuser = False
    is_active = True
    last_login = None
    _meta = _Meta()

    @property
    def pk(self):
        """Expone el ID como pk para compatibilidad con la sesion de Django."""
        return self.id

    def save(self, *args, **kwargs):
        """Evita que Django intente guardar last_login en la base."""
        return self

    def get_session_auth_hash(self):
        return f'sesion-{self.id}'

    def __init__(self, id_usuario, correo, id_rol, id_tecnico):
        self.id = id_usuario
        self.username = correo
        self.id_rol = id_rol          # 1 admin, 2 supervisor, 3 tecnico
        self.rol = {1: 'administrador', 2: 'supervisor', 3: 'tecnico'}.get(id_rol, 'desconocido')
        self.id_tecnico = id_tecnico
        self.backend = 'core.auth.UsuariosBackend'

    def __str__(self):
        return self.username


class UsuariosBackend(BaseBackend):
    def _buscar(self, **filtro):
        campo, valor = next(iter(filtro.items()))
        columna = 'IdUsuario' if campo == 'id' else 'Correo'
        with connection.cursor() as cursor:
            cursor.execute(
                f'SELECT IdUsuario, Correo, PasswordHash, IdRol, IdTecnico, Activo '
                f'FROM dbo.Usuarios WHERE {columna} = %s',
                [valor],
            )
            fila = cursor.fetchone()
        if not fila or not fila[5]:
            return None
        return SimpleUser(fila[0], fila[1], fila[3], fila[4])

    def authenticate(self, request, username=None, password=None, **kwargs):
        usuario = self._buscar(correo=username)
        if usuario is None:
            return None
        with connection.cursor() as cursor:
            cursor.execute(
                'SELECT PasswordHash FROM dbo.Usuarios WHERE IdUsuario = %s',
                [usuario.id],
            )
            hash_guardado = cursor.fetchone()[0]
        # valida la contrasena contra el hash guardado; no compara texto plano.
        if check_password(password, hash_guardado):
            return usuario
        return None

    def get_user(self, user_id):
        return self._buscar(id=user_id)
