from django.urls import path

from . import views

urlpatterns = [
    path('', views.dashboard, name='dashboard'),
    path('login/', views.login_view, name='login'),
    path('logout/', views.logout_view, name='logout'),
    path('orden/nueva/', views.abrir_orden, name='abrir_orden'),
    path('orden/asignar/', views.asignar, name='asignar'),
    path('intervencion/nueva/', views.registrar, name='registrar'),
    path('intervencion/notas/', views.ver_notas, name='ver_notas'),
    path('reporte/', views.reporte, name='reporte'),
    path('historial/', views.historial, name='historial'),
]
