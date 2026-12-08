"""En estos formularios se validan los datos antes de enviarlos a la base.

Los catalogos se cargan en listas desplegables para seleccionar registros reales y evitar capturar IDs a mano.
"""
from django import forms

from .models import Equipo, Orden, Repuesto, Tecnico


class LoginForm(forms.Form):
    correo = forms.EmailField(
        label='correo corporativo',
        widget=forms.EmailInput(attrs={
            'placeholder': 'nombre@empresa.com',
            'autocomplete': 'username',
            'autofocus': True,
        }),
    )
    password = forms.CharField(
        label='contrasena',
        widget=forms.PasswordInput(attrs={
            'placeholder': 'ingresa tu contrasena',
            'autocomplete': 'current-password',
        }),
    )


class AbrirOrdenForm(forms.Form):
    id_equipo = forms.TypedChoiceField(
        coerce=int,
        label='equipo',
        help_text='solo se muestran equipos registrados en el catalogo.',
    )
    prioridad = forms.TypedChoiceField(
        choices=[(1, 'Baja'), (2, 'Media'), (3, 'Alta')],
        coerce=int,
        label='prioridad',
        help_text='alta = atencion inmediata; baja = trabajo programado.',
    )

    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)
        self.fields['id_equipo'].choices = [
            (e.idequipo, f'{e.codigo} (id {e.idequipo}, {e.estado})')
            for e in Equipo.objects.order_by('codigo')
        ]


class AsignarForm(forms.Form):
    id_orden = forms.TypedChoiceField(
        coerce=int,
        label='orden abierta',
        help_text='solo aparecen ordenes en estado Abierta.',
    )
    id_tecnico = forms.TypedChoiceField(
        coerce=int,
        label='tecnico',
        help_text='solo se listan tecnicos activos.',
    )

    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)
        self.fields['id_orden'].choices = [
            (o.idorden, f'orden {o.idorden} - folio {o.folio}')
            for o in Orden.objects.filter(estado='Abierta').order_by('idorden')
        ]
        self.fields['id_tecnico'].choices = [
            (t.idtecnico, t.nombre)
            for t in Tecnico.objects.filter(activo=True).order_by('idtecnico')
        ]


class IntervencionForm(forms.Form):
    id_orden = forms.TypedChoiceField(
        coerce=int,
        label='orden asignada',
        help_text='solo se listan las ordenes que tienes asignadas.',
    )
    diagnostico = forms.CharField(
        max_length=4000,
        widget=forms.Textarea(attrs={
            'rows': 5,
            'placeholder': 'describe la falla encontrada y la causa raiz...',
        }),
        label='diagnostico',
    )
    nota_tecnica = forms.CharField(
        max_length=4000,
        widget=forms.Textarea(attrs={
            'rows': 4,
            'placeholder': 'trabajo realizado, pruebas y recomendaciones...',
        }),
        label='nota tecnica',
        help_text='se almacena cifrada con AES-256 en la base de datos.',
    )
    id_repuesto = forms.TypedChoiceField(
        coerce=int,
        label='repuesto',
        help_text='la existencia mostrada es la actual en inventario.',
    )
    cantidad = forms.IntegerField(
        min_value=1,
        label='cantidad',
        help_text='debe ser mayor que cero y no superar la existencia.',
    )

    def __init__(self, *args, id_tecnico=None, **kwargs):
        super().__init__(*args, **kwargs)
        if id_tecnico is None:
            ordenes = Orden.objects.none()
        else:
            ordenes = Orden.objects.filter(
                idtecnico=id_tecnico, estado__in=['Abierta', 'Asignada']
            )
        self.fields['id_orden'].choices = [
            (o.idorden, f'orden {o.idorden} - folio {o.folio}')
            for o in ordenes.order_by('idorden')
        ]
        self.fields['id_repuesto'].choices = [
            (r.idrepuesto, f'{r.sku} (stock {r.existencia})')
            for r in Repuesto.objects.order_by('sku')
        ]


class LeerNotasForm(forms.Form):
    id_intervencion = forms.TypedChoiceField(
        coerce=int,
        label='intervencion',
        help_text='selecciona una intervencion para ver su diagnostico y nota tecnica.',
    )

    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)
        # se cargan opciones en la vista para evitar dependencia de modelo administrado
        self.fields['id_intervencion'].choices = []
