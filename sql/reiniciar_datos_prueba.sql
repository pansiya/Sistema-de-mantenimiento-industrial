/*
 Script de reinicio de datos de prueba.

 Este script deja la base en un estado limpio para demostrar el flujo completo:
 - elimina ordenes, intervenciones, consumos, auditoria y errores de prueba
 - conserva catalogos y usuarios
 - restablece el stock inicial (repuesto 1 = 3, repuesto 2 = 11)
 - deja los equipos en estado Operativo

 Ejecucion recomendada: SSMS sobre ProyectoGestionBasesDeDatos.
*/
USE ProyectoGestionBasesDeDatos;
SET XACT_ABORT ON;
GO

-- 1. Elimina datos transaccionales respetando el orden de llaves foraneas.
DELETE FROM dbo.Consumos;
DELETE FROM dbo.IntervencionesNotas;
DELETE FROM dbo.Intervenciones;
DELETE FROM dbo.Ordenes;

-- 2. Restablece stock inicial y coloca los equipos en estado Operativo.
UPDATE dbo.Repuestos SET Existencia = CASE IdRepuesto WHEN 1 THEN 3 WHEN 2 THEN 11 END
WHERE IdRepuesto IN (1, 2);
UPDATE dbo.Equipos SET Estado = 'Operativo';

-- 3. Limpia auditoria y errores generados durante pruebas anteriores.
DELETE FROM dbo.AuditoriaIntervencionesInsert;
DELETE FROM dbo.AuditoriaIntervencionesUpdate;
DELETE FROM dbo.AuditoriaIntervencionesDelete;
DELETE FROM dbo.AuditoriaOrdenesInsert;
DELETE FROM dbo.AuditoriaOrdenesUpdate;
DELETE FROM dbo.AuditoriaOrdenesDelete;
DELETE FROM dbo.AuditoriaRepuestosInsert;
DELETE FROM dbo.AuditoriaRepuestosUpdate;
DELETE FROM dbo.AuditoriaRepuestosDelete;
DELETE FROM dbo.LogErrores;

-- 4. Reinicia identidades y la secuencia de folios para la demostracion.
DBCC CHECKIDENT ('dbo.Ordenes', RESEED, 0) WITH NO_INFOMSGS;
DBCC CHECKIDENT ('dbo.Intervenciones', RESEED, 0) WITH NO_INFOMSGS;
DBCC CHECKIDENT ('dbo.Consumos', RESEED, 0) WITH NO_INFOMSGS;
DBCC CHECKIDENT ('dbo.AuditoriaOrdenesInsert', RESEED, 0) WITH NO_INFOMSGS;
DBCC CHECKIDENT ('dbo.AuditoriaOrdenesUpdate', RESEED, 0) WITH NO_INFOMSGS;
DBCC CHECKIDENT ('dbo.AuditoriaOrdenesDelete', RESEED, 0) WITH NO_INFOMSGS;
DBCC CHECKIDENT ('dbo.AuditoriaIntervencionesInsert', RESEED, 0) WITH NO_INFOMSGS;
DBCC CHECKIDENT ('dbo.AuditoriaIntervencionesUpdate', RESEED, 0) WITH NO_INFOMSGS;
DBCC CHECKIDENT ('dbo.AuditoriaIntervencionesDelete', RESEED, 0) WITH NO_INFOMSGS;
DBCC CHECKIDENT ('dbo.AuditoriaRepuestosInsert', RESEED, 0) WITH NO_INFOMSGS;
DBCC CHECKIDENT ('dbo.AuditoriaRepuestosUpdate', RESEED, 0) WITH NO_INFOMSGS;
DBCC CHECKIDENT ('dbo.AuditoriaRepuestosDelete', RESEED, 0) WITH NO_INFOMSGS;
DBCC CHECKIDENT ('dbo.LogErrores', RESEED, 0) WITH NO_INFOMSGS;
ALTER SEQUENCE dbo.Seq_FolioOrden RESTART WITH 20260003;
GO

-- 5. Consulta de verificacion rapida del estado final.
SELECT (SELECT COUNT(*) FROM dbo.Ordenes) AS Ordenes,
       (SELECT COUNT(*) FROM dbo.Intervenciones) AS Intervenciones,
       (SELECT COUNT(*) FROM dbo.Consumos) AS Consumos,
       (SELECT COUNT(*) FROM dbo.AuditoriaOrdenesInsert) AS AudOrdenInsert,
       (SELECT COUNT(*) FROM dbo.AuditoriaOrdenesUpdate) AS AudOrdenUpdate,
       (SELECT COUNT(*) FROM dbo.AuditoriaOrdenesDelete) AS AudOrdenDelete,
       (SELECT COUNT(*) FROM dbo.AuditoriaIntervencionesInsert) AS AudIntervInsert,
       (SELECT COUNT(*) FROM dbo.AuditoriaIntervencionesUpdate) AS AudIntervUpdate,
       (SELECT COUNT(*) FROM dbo.AuditoriaIntervencionesDelete) AS AudIntervDelete,
       (SELECT COUNT(*) FROM dbo.AuditoriaRepuestosInsert) AS AudRepuestoInsert,
       (SELECT COUNT(*) FROM dbo.AuditoriaRepuestosUpdate) AS AudRepuestoUpdate,
       (SELECT COUNT(*) FROM dbo.AuditoriaRepuestosDelete) AS AudRepuestoDelete,
       (SELECT COUNT(*) FROM dbo.LogErrores) AS Errores,
       (SELECT Existencia FROM dbo.Repuestos WHERE IdRepuesto = 1) AS StockRepuesto1,
       (SELECT Existencia FROM dbo.Repuestos WHERE IdRepuesto = 2) AS StockRepuesto2;
GO
