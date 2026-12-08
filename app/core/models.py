"""Modelos de solo lectura porque las tablas ya existen en SQL Server."""
from django.db import models


class Area(models.Model):
    idarea = models.AutoField(primary_key=True, db_column='IdArea')
    nombre = models.CharField(max_length=80, db_column='Nombre')

    class Meta:
        managed = False
        db_table = 'Areas'


class Equipo(models.Model):
    idequipo = models.AutoField(primary_key=True, db_column='IdEquipo')
    idarea = models.IntegerField(db_column='IdArea')
    codigo = models.CharField(max_length=20, db_column='Codigo')
    estado = models.CharField(max_length=20, db_column='Estado')

    class Meta:
        managed = False
        db_table = 'Equipos'


class Tecnico(models.Model):
    idtecnico = models.AutoField(primary_key=True, db_column='IdTecnico')
    nombre = models.CharField(max_length=100, db_column='Nombre')
    correo = models.CharField(max_length=150, db_column='Correo')
    activo = models.BooleanField(db_column='Activo')

    class Meta:
        managed = False
        db_table = 'Tecnicos'


class Repuesto(models.Model):
    idrepuesto = models.AutoField(primary_key=True, db_column='IdRepuesto')
    sku = models.CharField(max_length=30, db_column='SKU')
    existencia = models.IntegerField(db_column='Existencia')

    class Meta:
        managed = False
        db_table = 'Repuestos'


class Orden(models.Model):
    idorden = models.AutoField(primary_key=True, db_column='IdOrden')
    folio = models.BigIntegerField(db_column='Folio')
    idequipo = models.IntegerField(db_column='IdEquipo')
    idtecnico = models.IntegerField(db_column='IdTecnico', null=True)
    apertura = models.DateTimeField(db_column='Apertura')
    cierre = models.DateTimeField(db_column='Cierre', null=True)
    estado = models.CharField(max_length=15, db_column='Estado')
    prioridad = models.IntegerField(db_column='Prioridad')

    class Meta:
        managed = False
        db_table = 'Ordenes'
