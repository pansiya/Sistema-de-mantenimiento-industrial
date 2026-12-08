"""Vistas web: validan permisos por rol y ejecutan la operacion en SQL Server."""
import re

from django.contrib.auth import authenticate, login, logout
from django.db import connection
from django.shortcuts import redirect, render

from .decorators import roles_permitidos
from .forms import AbrirOrdenForm, AsignarForm, IntervencionForm, LeerNotasForm, LoginForm
from .models import Equipo


META_ABRIR = {
    'objeto': 'dbo.prd_AbrirOrden',
    'pasos': [
        'valida que el equipo exista y que la prioridad sea valida.',
        'genera el folio con NEXT VALUE FOR dbo.Seq_FolioOrden.',
        'inserta la orden en estado Abierta.',
        'marca el equipo como En falla y registra auditoria.',
    ],
    'nota': 'la secuencia evita folios duplicados cuando dos usuarios abren una orden al mismo tiempo.',
}

META_ASIGNAR = {
    'objeto': 'dbo.prd_AsignarTecnico',
    'pasos': [
        'verifica que el tecnico exista y este activo.',
        'confirma que la orden siga en estado Abierta.',
        'actualiza el tecnico y cambia el estado a Asignada.',
        'el trigger guarda los valores anteriores y nuevos.',
    ],
    'nota': 'la reasignacion se controla en el procedimiento almacenado.',
}

META_REGISTRAR = {
    'objeto': 'dbo.prd_RegistrarIntervencion',
    'pasos': [
        'comprueba que la orden pertenezca al tecnico autenticado.',
        'registra la intervencion y cifra las notas con AES-256.',
        'descuenta el repuesto del inventario.',
        'cierra la orden en la misma transaccion.',
    ],
    'nota': 'si no hay existencia suficiente, el error 50013 revierte la intervencion y el consumo por completo.',
}


def _normalizar_ordenes(ordenes):
    """Prepara claves de estado/prioridad y calcula resumen del tablero."""
    resumen = {
        'total': len(ordenes),
        'abiertas': 0,
        'asignadas': 0,
        'cerradas': 0,
        'prioridad_alta': 0,
    }
    for orden in ordenes:
        estado = (orden.get('estado') or '').strip()
        orden['estado_clave'] = estado.lower()

        prioridad = orden.get('prioridad')
        if isinstance(prioridad, int):
            texto = {1: 'Baja', 2: 'Media', 3: 'Alta'}.get(prioridad, 'Sin definir')
        else:
            texto = (prioridad or 'Sin definir').strip()
        orden['prioridad_texto'] = texto
        orden['prioridad_clave'] = texto.lower()

        if estado == 'Abierta':
            resumen['abiertas'] += 1
        elif estado == 'Asignada':
            resumen['asignadas'] += 1
        elif estado == 'Cerrada':
            resumen['cerradas'] += 1
        if texto == 'Alta':
            resumen['prioridad_alta'] += 1
    return resumen


def filas(sql, parametros=None):
    with connection.cursor() as cursor:
        cursor.execute(sql, parametros or [])
        columnas = [columna[0].lower() for columna in cursor.description]
        return [dict(zip(columnas, fila)) for fila in cursor.fetchall()]


def mensaje_error(exc):
    """Extrae un mensaje util de SQL Server."""
    texto = str(exc)
    if '[SQL Server]' in texto:
        texto = texto.split('[SQL Server]')[-1]
    texto = texto.split('(SQLExecDirectW)')[0]
    coincidencia = re.search(r'^(.*?)\s*\((\d{4,5})\)', texto)
    if coincidencia:
        return f'{coincidencia.group(1).strip()} (codigo {coincidencia.group(2)})'
    return texto.strip(" ')")


def login_view(request):
    if request.method == 'POST':
        formulario = LoginForm(request.POST)
        if formulario.is_valid():
            usuario = authenticate(
                request,
                username=formulario.cleaned_data['correo'],
                password=formulario.cleaned_data['password'],
            )
            if usuario is not None:
                # se reinicia la sesion anterior para evitar mezclar usuarios.
                logout(request)
                login(request, usuario)
                return redirect('dashboard')
        return render(request, 'login.html', {
            'form': formulario,
            'error': 'credenciales incorrectas o usuario inactivo',
        })
    return render(request, 'login.html', {'form': LoginForm()})


def logout_view(request):
    logout(request)
    return redirect('login')


def dashboard(request):
    if not request.user.is_authenticated:
        return redirect('login')
    if request.user.id_rol == 3:  # tecnico: SESSION_CONTEXT filtra en la BD
        ordenes = filas('SELECT * FROM dbo.v_MisOrdenes ORDER BY IdOrden DESC')
    else:
        ordenes = filas('SELECT * FROM dbo.v_TableroOrdenes ORDER BY IdOrden DESC')
    return render(request, 'dashboard.html', {
        'ordenes': ordenes,
        'resumen': _normalizar_ordenes(ordenes),
    })


@roles_permitidos(1, 2)
def abrir_orden(request):
    error = None
    if request.method == 'POST':
        formulario = AbrirOrdenForm(request.POST)
        if formulario.is_valid():
            try:
                with connection.cursor() as cursor:
                    cursor.execute(
                        'DECLARE @IdOrden INT; '
                        'EXEC dbo.prd_AbrirOrden @IdEquipo=%s, @Prioridad=%s, '
                        '@IdOrden=@IdOrden OUTPUT; SELECT @IdOrden;',
                        [formulario.cleaned_data['id_equipo'],
                         formulario.cleaned_data['prioridad']],
                    )
                return redirect('dashboard')
            except Exception as exc:
                error = mensaje_error(exc)
    else:
        formulario = AbrirOrdenForm()
    return render(request, 'formulario.html', {
        'form': formulario, 'error': error, 'titulo': 'Abrir orden',
        'meta': META_ABRIR,
    })


@roles_permitidos(1, 2)
def asignar(request):
    error = None
    if request.method == 'POST':
        formulario = AsignarForm(request.POST)
        if formulario.is_valid():
            try:
                with connection.cursor() as cursor:
                    cursor.execute(
                        'EXEC dbo.prd_AsignarTecnico @IdOrden=%s, @IdTecnico=%s;',
                        [formulario.cleaned_data['id_orden'],
                         formulario.cleaned_data['id_tecnico']],
                    )
                return redirect('dashboard')
            except Exception as exc:
                error = mensaje_error(exc)
    else:
        formulario = AsignarForm()
    return render(request, 'formulario.html', {
        'form': formulario, 'error': error, 'titulo': 'Asignar tecnico',
        'meta': META_ASIGNAR,
    })


@roles_permitidos(3)
def registrar(request):
    """Registra la intervencion y cierra la orden en una sola transaccion."""
    error = None
    if request.method == 'POST':
        formulario = IntervencionForm(request.POST, id_tecnico=request.user.id_tecnico)
        if formulario.is_valid():
            datos = formulario.cleaned_data
            try:
                with connection.cursor() as cursor:
                    cursor.execute(
                        'EXEC dbo.prd_RegistrarIntervencion @IdOrden=%s, '
                        '@IdTecnico=%s, @Diagnostico=%s, @NotaTecnica=%s, '
                        '@IdRepuesto=%s, @Cantidad=%s;',
                        [datos['id_orden'], request.user.id_tecnico,
                         datos['diagnostico'], datos['nota_tecnica'],
                         datos['id_repuesto'], datos['cantidad']],
                    )
                return redirect('dashboard')
            except Exception as exc:
                error = mensaje_error(exc)
    else:
        formulario = IntervencionForm(id_tecnico=request.user.id_tecnico)
    return render(request, 'formulario.html', {
        'form': formulario,
        'error': error,
        'titulo': 'Registrar intervencion y cerrar orden',
        'meta': META_REGISTRAR,
    })


@roles_permitidos(1, 2)
def reporte(request):
    datos = filas('EXEC dbo.prd_ReporteFallasArea;')
    return render(request, 'reporte.html', {'filas': datos})


@roles_permitidos(1, 2, 3)
def historial(request):
    id_equipo = request.GET.get('id_equipo', '')
    if id_equipo.isdigit():
        datos = filas('EXEC dbo.prd_HistorialEquipo @IdEquipo=%s', [int(id_equipo)])
    else:
        datos = filas('SELECT * FROM dbo.v_HistorialEquipos '
                      'ORDER BY RankFallas, Codigo')
    return render(request, 'historial.html', {
        'filas': datos,
        'id_equipo': id_equipo,
        'equipos': Equipo.objects.order_by('codigo'),
    })


@roles_permitidos(1, 2)
def ver_notas(request):
    """Consulta notas de intervencion (descifrado mediante prd_LeerNotas)."""
    error = None
    nota = None
    opciones = filas(
        'SELECT i.IdIntervencion, i.IdOrden, o.Folio, '
        "CONVERT(varchar(16), i.Fecha, 120) AS Fecha, "
        'e.Codigo AS Equipo, t.Nombre AS Tecnico '
        'FROM dbo.Intervenciones i '
        'JOIN dbo.Ordenes o ON o.IdOrden = i.IdOrden '
        'JOIN dbo.Equipos e ON e.IdEquipo = o.IdEquipo '
        'LEFT JOIN dbo.Tecnicos t ON t.IdTecnico = o.IdTecnico '
        'ORDER BY i.IdIntervencion DESC'
    )

    formulario = LeerNotasForm(request.GET or None)
    formulario.fields['id_intervencion'].choices = [('', 'selecciona una intervencion')] + [
        (
            r['idintervencion'],
            f"intervencion {r['idintervencion']} - orden {r['idorden']} (folio {r['folio']}) - {r['equipo']} - {r['fecha']}"
        )
        for r in opciones
    ]

    id_sel = request.GET.get('id_intervencion', '').strip()
    if id_sel:
        if id_sel.isdigit() and any(str(r['idintervencion']) == id_sel for r in opciones):
            try:
                datos = filas('EXEC dbo.prd_LeerNotas @IdIntervencion=%s', [int(id_sel)])
                if datos:
                    nota = datos[0]
                    nota['idintervencion'] = int(id_sel)
                    # agregar contexto de la intervencion seleccionada
                    for r in opciones:
                        if str(r['idintervencion']) == id_sel:
                            nota['folio'] = r['folio']
                            nota['equipo'] = r['equipo']
                            nota['tecnico'] = r.get('tecnico')
                            nota['fecha'] = r.get('fecha')
                            nota['idorden'] = r.get('idorden')
                            break
                else:
                    error = 'no se encontro la intervencion seleccionada.'
            except Exception as exc:
                error = mensaje_error(exc)
        else:
            error = 'la intervencion seleccionada no es valida.'

    return render(request, 'notas.html', {
        'form': formulario,
        'nota': nota,
        'error': error,
        'opciones': opciones,
    })
