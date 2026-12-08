"""Decoradores de control de acceso por rol."""
from functools import wraps

from django.contrib import messages
from django.shortcuts import redirect


def roles_permitidos(*ids):
    """Permite el acceso solo a los roles indicados (id_rol)."""
    def decorador(vista):
        @wraps(vista)
        def wrapper(request, *args, **kwargs):
            if not request.user.is_authenticated:
                return redirect('login')
            if request.user.id_rol not in ids:
                messages.error(
                    request,
                    f'tu rol ({request.user.rol}) no permite esta accion.',
                )
                return redirect('dashboard')
            return vista(request, *args, **kwargs)
        return wrapper
    return decorador
