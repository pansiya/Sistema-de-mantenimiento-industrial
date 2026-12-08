"""En este middleware publico el IdTecnico en SESSION_CONTEXT para que la base filtre v_MisOrdenes."""
from django.db import connection


class SessionContextMiddleware:
    def __init__(self, get_response):
        self.get_response = get_response

    def __call__(self, request):
        usuario = getattr(request, 'user', None)
        if usuario is not None and usuario.is_authenticated:
            id_tecnico = getattr(usuario, 'id_tecnico', None) or 0
            with connection.cursor() as cursor:
                cursor.execute(
                    "EXEC sp_set_session_context @key=N'IdTecnico', @value=%s;",
                    [id_tecnico],
                )
        return self.get_response(request)
