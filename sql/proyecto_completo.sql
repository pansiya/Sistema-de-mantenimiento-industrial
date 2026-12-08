/*
 PROYECTO_COMPLETO.SQL - Sistema de Mantenimiento Industrial
 Secciones: Base de datos | Tablas | Datos | Indices | Triggers |
            PROCEDIMIENTOS | VISTAS Y REPORTES | SEGURIDAD | CASO DE ACEPTACION
*/
USE master;
GO
-- Reinicia la base anterior si existe para iniciar con una instalacion limpia.
DROP DATABASE IF EXISTS ProyectoGestionBasesDeDatos;
GO
-- Crea la base de datos del proyecto.
CREATE DATABASE ProyectoGestionBasesDeDatos;
GO
-- Selecciona la base de datos para ejecutar el resto del script.
USE ProyectoGestionBasesDeDatos;
GO

/* ============================== 2. TABLAS ============================== */
-- Secuencia para generar folios unicos y consecutivos sin usar MAX+1.
CREATE SEQUENCE dbo.Seq_FolioOrden AS BIGINT START WITH 20260003 INCREMENT BY 1;

-- Catalogo de areas de mantenimiento.
CREATE TABLE dbo.Areas (
 IdArea INT PRIMARY KEY,
 Nombre NVARCHAR(80) NOT NULL UNIQUE
);

-- Catalogo de equipos; cada equipo pertenece a un area y tiene un estado.
CREATE TABLE dbo.Equipos (
 IdEquipo INT PRIMARY KEY,
 IdArea INT NOT NULL REFERENCES dbo.Areas(IdArea),
 Codigo VARCHAR(20) NOT NULL UNIQUE,
 Estado VARCHAR(20) NOT NULL CHECK (Estado IN ('Operativo','En falla','En Revision'))
);

-- Catalogo de tecnicos que pueden atender ordenes.
CREATE TABLE dbo.Tecnicos (
 IdTecnico INT PRIMARY KEY,
 Nombre NVARCHAR(100) NOT NULL,
 Correo VARCHAR(150) NOT NULL UNIQUE,
 Activo BIT NOT NULL DEFAULT 1
);

-- Catalogo de roles del sistema.
CREATE TABLE dbo.Roles (
 IdRol INT PRIMARY KEY,
 Nombre VARCHAR(50) NOT NULL UNIQUE
);

-- Usuarios de la aplicacion: correo, rol, tecnico asociado y hash de contrasena.
CREATE TABLE dbo.Usuarios (
 IdUsuario INT PRIMARY KEY,
 IdRol INT NOT NULL REFERENCES dbo.Roles(IdRol),
 IdTecnico INT NULL REFERENCES dbo.Tecnicos(IdTecnico),
 Correo VARCHAR(150) NOT NULL UNIQUE,
 PasswordHash VARCHAR(255) NOT NULL,
 Activo BIT NOT NULL DEFAULT 1
);

-- Ordenes de mantenimiento con folio, estado, prioridad y fechas.
CREATE TABLE dbo.Ordenes (
 IdOrden INT IDENTITY(1,1) PRIMARY KEY,
 Folio BIGINT NOT NULL UNIQUE,
 IdEquipo INT NOT NULL REFERENCES dbo.Equipos(IdEquipo),
 IdTecnico INT NULL REFERENCES dbo.Tecnicos(IdTecnico),
 Apertura DATETIME2(0) NOT NULL DEFAULT GETDATE(),
 Cierre DATETIME2(0) NULL,
 Estado VARCHAR(20) NOT NULL DEFAULT 'Abierta'
  CHECK (Estado IN ('Abierta','Asignada','Cerrada')),
 Prioridad TINYINT NOT NULL CHECK (Prioridad BETWEEN 1 AND 3)
);

-- Intervenciones registradas para cada orden.
CREATE TABLE dbo.Intervenciones (
 IdIntervencion INT IDENTITY(1,1) PRIMARY KEY,
 IdOrden INT NOT NULL REFERENCES dbo.Ordenes(IdOrden),
 Fecha DATETIME2(0) NOT NULL DEFAULT GETDATE()
);

-- Notas de intervencion almacenadas cifradas en VARBINARY.
CREATE TABLE dbo.IntervencionesNotas (
 IdIntervencion INT PRIMARY KEY REFERENCES dbo.Intervenciones(IdIntervencion),
 Diagnostico VARBINARY(8000) NULL,
 NotaTecnica VARBINARY(8000) NULL
);

-- Inventario de repuestos con existencia no negativa.
CREATE TABLE dbo.Repuestos (
 IdRepuesto INT PRIMARY KEY,
 SKU VARCHAR(30) NOT NULL UNIQUE,
 Existencia INT NOT NULL DEFAULT 0 CHECK (Existencia >= 0)
);

-- Consumo de repuestos por intervencion.
CREATE TABLE dbo.Consumos (
 IdConsumo INT IDENTITY(1,1) PRIMARY KEY,
 IdIntervencion INT NOT NULL REFERENCES dbo.Intervenciones(IdIntervencion),
 IdRepuesto INT NOT NULL REFERENCES dbo.Repuestos(IdRepuesto),
 Cantidad INT NOT NULL CHECK (Cantidad > 0),
 UNIQUE (IdIntervencion, IdRepuesto)
);
GO

-- Auditoria de ordenes: una tabla por tipo de operacion.
CREATE TABLE dbo.AuditoriaOrdenesInsert (
 IdAuditoria INT IDENTITY(1,1) PRIMARY KEY,
 IdOrden INT NULL,
 FechaEvento DATETIME2(0) NOT NULL DEFAULT GETDATE(),
 Usuario NVARCHAR(128),
 ValoresNuevos NVARCHAR(MAX)
);

CREATE TABLE dbo.AuditoriaOrdenesUpdate (
 IdAuditoria INT IDENTITY(1,1) PRIMARY KEY,
 IdOrden INT NULL,
 FechaEvento DATETIME2(0) NOT NULL DEFAULT GETDATE(),
 Usuario NVARCHAR(128),
 ValoresAnteriores NVARCHAR(MAX),
 ValoresNuevos NVARCHAR(MAX)
);

CREATE TABLE dbo.AuditoriaOrdenesDelete (
 IdAuditoria INT IDENTITY(1,1) PRIMARY KEY,
 IdOrden INT NULL,
 FechaEvento DATETIME2(0) NOT NULL DEFAULT GETDATE(),
 Usuario NVARCHAR(128),
 ValoresAnteriores NVARCHAR(MAX)
);

-- Auditoria de intervenciones: una tabla por tipo de operacion.
CREATE TABLE dbo.AuditoriaIntervencionesInsert (
 IdAuditoria INT IDENTITY(1,1) PRIMARY KEY,
 IdIntervencion INT NULL,
 FechaEvento DATETIME2(0) NOT NULL DEFAULT GETDATE(),
 Usuario NVARCHAR(128),
 ValoresNuevos NVARCHAR(MAX)
);

CREATE TABLE dbo.AuditoriaIntervencionesUpdate (
 IdAuditoria INT IDENTITY(1,1) PRIMARY KEY,
 IdIntervencion INT NULL,
 FechaEvento DATETIME2(0) NOT NULL DEFAULT GETDATE(),
 Usuario NVARCHAR(128),
 ValoresAnteriores NVARCHAR(MAX),
 ValoresNuevos NVARCHAR(MAX)
);

CREATE TABLE dbo.AuditoriaIntervencionesDelete (
 IdAuditoria INT IDENTITY(1,1) PRIMARY KEY,
 IdIntervencion INT NULL,
 FechaEvento DATETIME2(0) NOT NULL DEFAULT GETDATE(),
 Usuario NVARCHAR(128),
 ValoresAnteriores NVARCHAR(MAX)
);

-- Auditoria de repuestos: una tabla por tipo de operacion.
CREATE TABLE dbo.AuditoriaRepuestosInsert (
 IdAuditoria INT IDENTITY(1,1) PRIMARY KEY,
 IdRepuesto INT NULL,
 FechaEvento DATETIME2(0) NOT NULL DEFAULT GETDATE(),
 Usuario NVARCHAR(128),
 ValoresNuevos NVARCHAR(MAX)
);

CREATE TABLE dbo.AuditoriaRepuestosUpdate (
 IdAuditoria INT IDENTITY(1,1) PRIMARY KEY,
 IdRepuesto INT NULL,
 FechaEvento DATETIME2(0) NOT NULL DEFAULT GETDATE(),
 Usuario NVARCHAR(128),
 ValoresAnteriores NVARCHAR(MAX),
 ValoresNuevos NVARCHAR(MAX)
);

CREATE TABLE dbo.AuditoriaRepuestosDelete (
 IdAuditoria INT IDENTITY(1,1) PRIMARY KEY,
 IdRepuesto INT NULL,
 FechaEvento DATETIME2(0) NOT NULL DEFAULT GETDATE(),
 Usuario NVARCHAR(128),
 ValoresAnteriores NVARCHAR(MAX)
);

-- Registro de errores capturados por los procedimientos.
CREATE TABLE dbo.LogErrores (
 IdError INT IDENTITY(1,1) PRIMARY KEY,
 Fecha DATETIME2(0) NOT NULL DEFAULT GETDATE(),
 Origen VARCHAR(150),
 NumeroError INT,
 Mensaje NVARCHAR(4000),
 Usuario NVARCHAR(128),
 IdOrden INT
);
GO

/* ============================== 3. DATOS INICIALES ============================== */
-- Datos de ejemplo: areas y equipos.
INSERT INTO dbo.Areas VALUES (1,N'Mantenimiento Industrial'),(2,N'Control de Calidad');
INSERT INTO dbo.Equipos VALUES
 (1,1,'EQ-MNT-001','Operativo'),
 (2,2,'EQ-CAL-002','En Revision');

-- Datos de ejemplo: repuestos.
INSERT INTO dbo.Repuestos VALUES (1,'Rodamiento 6205',23),(2,'Sensor PT100',11);

-- Datos de ejemplo: tecnicos.
INSERT INTO dbo.Tecnicos VALUES
 (1,N'Juan Antonio','juan@empresa.com',1),
 (2,N'Dante Said','dante@empresa.com',1);

-- Datos iniciales: roles del sistema.
INSERT INTO dbo.Roles VALUES (1,'Administrador'),(2,'Supervisor'),(3,'Tecnico');

-- Usuarios base; la contrasena real se actualiza despues con inicializar_usuarios.py.
-- Cada tecnico tiene su cuenta vinculada a su registro en dbo.Tecnicos.
INSERT INTO dbo.Usuarios VALUES
 (1,1,NULL,'cmendoza@empresa.com','HASH_ADMIN',1),
 (2,2,NULL,'supervisor@empresa.com','HASH_SUPERVISOR',1),
 (3,3,2,'dante@empresa.com','HASH_TECNICO_DANTE',1),
 (4,3,1,'juan@empresa.com','HASH_TECNICO_JUAN',1);

-- Datos de ejemplo: una orden cerrada y una orden abierta.
SET IDENTITY_INSERT dbo.Ordenes ON;
INSERT INTO dbo.Ordenes (IdOrden,Folio,IdEquipo,IdTecnico,Apertura,Cierre,Estado,Prioridad) VALUES
 (1,20260001,1,1,'2026-11-20T08:30:00','2026-11-20T15:45:00','Cerrada',3),
 (2,20260002,2,NULL,'2026-11-25T10:15:00',NULL,'Abierta',2);
SET IDENTITY_INSERT dbo.Ordenes OFF;

-- Datos de ejemplo: intervenciones.
SET IDENTITY_INSERT dbo.Intervenciones ON;
INSERT INTO dbo.Intervenciones (IdIntervencion,IdOrden,Fecha) VALUES
 (1,1,'2026-11-20T11:00:00'),
 (2,2,'2026-11-25T12:00:00');
SET IDENTITY_INSERT dbo.Intervenciones OFF;

-- Notas base; el contenido cifrado se actualiza en la seccion de seguridad.
INSERT INTO dbo.IntervencionesNotas VALUES (1,NULL,NULL),(2,NULL,NULL);

-- Datos de ejemplo: consumos de repuestos.
SET IDENTITY_INSERT dbo.Consumos ON;
INSERT INTO dbo.Consumos (IdConsumo,IdIntervencion,IdRepuesto,Cantidad) VALUES
 (1,1,1,2),
 (2,2,2,1);
SET IDENTITY_INSERT dbo.Consumos OFF;
GO

/* ============================== 4. INDICES ============================== */
-- Consulta de referencia antes de crear indices (puede usar Table Scan).
SET STATISTICS IO ON;
SELECT IdTecnico, Nombre FROM dbo.Tecnicos WHERE Correo = 'juan@empresa.com';
SELECT IdOrden, Folio FROM dbo.Ordenes WHERE Estado = 'Abierta' AND Apertura >= '2026-11-01';
SET STATISTICS IO OFF;
GO

-- Indice para buscar tecnicos por correo.
CREATE INDEX IX_Tecnicos_Correo ON dbo.Tecnicos(Correo);
-- Indice para filtrar ordenes abiertas por fecha.
CREATE INDEX IX_Ordenes_Estado_Apertura ON dbo.Ordenes(Estado, Apertura);
-- Indice para buscar intervenciones por orden.
CREATE INDEX IX_Intervenciones_IdOrden ON dbo.Intervenciones(IdOrden);
GO

-- La misma consulta despues del indice debe permitir Index Seek.
SET STATISTICS IO ON;
SELECT IdTecnico, Nombre FROM dbo.Tecnicos WHERE Correo = 'juan@empresa.com';
SELECT IdOrden, Folio FROM dbo.Ordenes WHERE Estado = 'Abierta' AND Apertura >= '2026-11-01';
SET STATISTICS IO OFF;
GO

/* ============================== 5. TRIGGERS ============================== */
-- Los triggers registran cambios usando INSERT ... SELECT desde inserted o deleted.
-- Cada operacion se registra en su propia tabla de auditoria.
-- ORIGINAL_LOGIN() identifica al usuario real cuando los procedimientos se ejecutan como dueno (EXECUTE AS OWNER).

-- ORDENES
-- trg_Ordenes_Insert: registra el alta de una orden.
CREATE OR ALTER TRIGGER dbo.trg_Ordenes_Insert ON dbo.Ordenes AFTER INSERT AS
BEGIN
 INSERT INTO dbo.AuditoriaOrdenesInsert (IdOrden,FechaEvento,Usuario,ValoresNuevos)
 SELECT IdOrden,GETDATE(),ORIGINAL_LOGIN(),
        CONCAT('Folio=',Folio,'; Estado=',Estado,'; Prioridad=',Prioridad,'; Tecnico=',IdTecnico)
 FROM inserted;
END
GO

-- trg_Ordenes_Update: registra los cambios de una orden.
CREATE OR ALTER TRIGGER dbo.trg_Ordenes_Update ON dbo.Ordenes AFTER UPDATE AS
BEGIN
 INSERT INTO dbo.AuditoriaOrdenesUpdate (IdOrden,FechaEvento,Usuario,ValoresAnteriores,ValoresNuevos)
 SELECT i.IdOrden,GETDATE(),ORIGINAL_LOGIN(),
        CONCAT('Estado=',d.Estado,'; Prioridad=',d.Prioridad,'; Tecnico=',d.IdTecnico),
        CONCAT('Estado=',i.Estado,'; Prioridad=',i.Prioridad,'; Tecnico=',i.IdTecnico)
 FROM inserted i JOIN deleted d ON d.IdOrden = i.IdOrden;
END
GO

-- trg_Ordenes_Delete: registra la eliminacion de una orden.
CREATE OR ALTER TRIGGER dbo.trg_Ordenes_Delete ON dbo.Ordenes AFTER DELETE AS
BEGIN
 INSERT INTO dbo.AuditoriaOrdenesDelete (IdOrden,FechaEvento,Usuario,ValoresAnteriores)
 SELECT IdOrden,GETDATE(),ORIGINAL_LOGIN(),
        CONCAT('Folio=',Folio,'; Estado=',Estado,'; Prioridad=',Prioridad)
 FROM deleted;
END
GO

-- INTERVENCIONES
-- trg_Intervenciones_Insert: registra el alta de una intervencion.
CREATE OR ALTER TRIGGER dbo.trg_Intervenciones_Insert ON dbo.Intervenciones AFTER INSERT AS
BEGIN
 INSERT INTO dbo.AuditoriaIntervencionesInsert (IdIntervencion,FechaEvento,Usuario,ValoresNuevos)
 SELECT IdIntervencion,GETDATE(),ORIGINAL_LOGIN(),
        CONCAT('IdOrden=',IdOrden,'; Fecha=',Fecha)
 FROM inserted;
END
GO

-- trg_Intervenciones_Update: registra los cambios de una intervencion.
CREATE OR ALTER TRIGGER dbo.trg_Intervenciones_Update ON dbo.Intervenciones AFTER UPDATE AS
BEGIN
 INSERT INTO dbo.AuditoriaIntervencionesUpdate (IdIntervencion,FechaEvento,Usuario,ValoresAnteriores,ValoresNuevos)
 SELECT i.IdIntervencion,GETDATE(),ORIGINAL_LOGIN(),
        CONCAT('IdOrden=',d.IdOrden,'; Fecha=',d.Fecha),
        CONCAT('IdOrden=',i.IdOrden,'; Fecha=',i.Fecha)
 FROM inserted i JOIN deleted d ON d.IdIntervencion = i.IdIntervencion;
END
GO

-- trg_Intervenciones_Delete: registra la eliminacion de una intervencion.
CREATE OR ALTER TRIGGER dbo.trg_Intervenciones_Delete ON dbo.Intervenciones AFTER DELETE AS
BEGIN
 INSERT INTO dbo.AuditoriaIntervencionesDelete (IdIntervencion,FechaEvento,Usuario,ValoresAnteriores)
 SELECT IdIntervencion,GETDATE(),ORIGINAL_LOGIN(),
        CONCAT('IdOrden=',IdOrden,'; Fecha=',Fecha)
 FROM deleted;
END
GO

-- REPUESTOS
-- trg_Repuestos_Insert: registra el alta de un repuesto.
CREATE OR ALTER TRIGGER dbo.trg_Repuestos_Insert ON dbo.Repuestos AFTER INSERT AS
BEGIN
 INSERT INTO dbo.AuditoriaRepuestosInsert (IdRepuesto,FechaEvento,Usuario,ValoresNuevos)
 SELECT IdRepuesto,GETDATE(),ORIGINAL_LOGIN(),
        CONCAT('SKU=',SKU,'; Existencia=',Existencia)
 FROM inserted;
END
GO

-- trg_Repuestos_Update: registra los cambios de un repuesto.
CREATE OR ALTER TRIGGER dbo.trg_Repuestos_Update ON dbo.Repuestos AFTER UPDATE AS
BEGIN
 INSERT INTO dbo.AuditoriaRepuestosUpdate (IdRepuesto,FechaEvento,Usuario,ValoresAnteriores,ValoresNuevos)
 SELECT i.IdRepuesto,GETDATE(),ORIGINAL_LOGIN(),
        CONCAT('SKU=',d.SKU,'; Existencia=',d.Existencia),
        CONCAT('SKU=',i.SKU,'; Existencia=',i.Existencia)
 FROM inserted i JOIN deleted d ON d.IdRepuesto = i.IdRepuesto;
END
GO

-- trg_Repuestos_Delete: registra la eliminacion de un repuesto.
CREATE OR ALTER TRIGGER dbo.trg_Repuestos_Delete ON dbo.Repuestos AFTER DELETE AS
BEGIN
 INSERT INTO dbo.AuditoriaRepuestosDelete (IdRepuesto,FechaEvento,Usuario,ValoresAnteriores)
 SELECT IdRepuesto,GETDATE(),ORIGINAL_LOGIN(),
        CONCAT('SKU=',SKU,'; Existencia=',Existencia)
 FROM deleted;
END
GO

-- ESTADO DEL EQUIPO
-- trg_EquipoAlCerrarOrden: marca el equipo como Operativo cuando ya no tiene ordenes abiertas.
CREATE OR ALTER TRIGGER dbo.trg_EquipoAlCerrarOrden ON dbo.Ordenes AFTER UPDATE AS
BEGIN
 UPDATE e SET Estado = CASE
   WHEN EXISTS (SELECT 1 FROM dbo.Ordenes o WHERE o.IdEquipo=e.IdEquipo
                AND o.Estado IN ('Abierta','Asignada')) THEN 'En falla'
   ELSE 'Operativo' END
 FROM dbo.Equipos e
 WHERE e.IdEquipo IN (SELECT DISTINCT i.IdEquipo FROM inserted i WHERE i.Estado='Cerrada');
END
GO

/* ============================== 6. PROCEDIMIENTOS ALMACENADOS ============================== */
-- Patron general: BEGIN TRY -> BEGIN TRAN -> validar -> ejecutar cambios -> COMMIT.
-- En CATCH: si hay transaccion activa hace ROLLBACK, registra en LogErrores y relanza el error.
-- EXECUTE AS OWNER: las operaciones de escritura se realizan mediante estos procedimientos.
-- El Id insertado se recupera con SELECT por folio o con MAX (sin usar SCOPE_IDENTITY()).

-- prd_AbrirOrden: valida datos, genera folio, crea la orden y marca el equipo en falla.
CREATE OR ALTER PROCEDURE dbo.prd_AbrirOrden @IdEquipo INT,@Prioridad TINYINT,@IdOrden INT OUTPUT
WITH EXECUTE AS OWNER AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @Folio BIGINT;
 BEGIN TRY
  BEGIN TRAN;
  IF NOT EXISTS (SELECT 1 FROM dbo.Equipos WHERE IdEquipo=@IdEquipo) THROW 50001,'Equipo no existe',1;
  IF @Prioridad NOT BETWEEN 1 AND 3 THROW 50002,'Prioridad 1=Baja 2=Media 3=Alta',1;
  SET @Folio = NEXT VALUE FOR dbo.Seq_FolioOrden;
  INSERT INTO dbo.Ordenes (Folio,IdEquipo,Apertura,Estado,Prioridad)
  VALUES (@Folio,@IdEquipo,GETDATE(),'Abierta',@Prioridad);
  SELECT @IdOrden = IdOrden FROM dbo.Ordenes WHERE Folio = @Folio;
  UPDATE dbo.Equipos SET Estado='En falla' WHERE IdEquipo=@IdEquipo;
  COMMIT;
 END TRY
 BEGIN CATCH
  IF @@TRANCOUNT > 0 ROLLBACK;
  INSERT INTO dbo.LogErrores (Origen,NumeroError,Mensaje,Usuario,IdOrden)
  VALUES (ERROR_PROCEDURE(),ERROR_NUMBER(),ERROR_MESSAGE(),ORIGINAL_LOGIN(),@IdOrden);
  THROW;
 END CATCH
END
GO

-- prd_AsignarTecnico: valida tecnico activo y orden abierta, luego asigna la orden.
CREATE OR ALTER PROCEDURE dbo.prd_AsignarTecnico @IdOrden INT,@IdTecnico INT
WITH EXECUTE AS OWNER AS
BEGIN
 SET NOCOUNT ON;
 BEGIN TRY
  BEGIN TRAN;
  IF NOT EXISTS (SELECT 1 FROM dbo.Tecnicos WHERE IdTecnico=@IdTecnico AND Activo=1)
    THROW 50003,'Tecnico inexistente o inactivo',1;
  IF NOT EXISTS (SELECT 1 FROM dbo.Ordenes WHERE IdOrden=@IdOrden AND Estado='Abierta')
    THROW 50004,'La orden debe estar abierta',1;
  UPDATE dbo.Ordenes SET IdTecnico=@IdTecnico,Estado='Asignada' WHERE IdOrden=@IdOrden;
  COMMIT;
 END TRY
 BEGIN CATCH
  IF @@TRANCOUNT > 0 ROLLBACK;
  INSERT INTO dbo.LogErrores (Origen,NumeroError,Mensaje,Usuario,IdOrden)
  VALUES (ERROR_PROCEDURE(),ERROR_NUMBER(),ERROR_MESSAGE(),ORIGINAL_LOGIN(),@IdOrden);
  THROW;
 END CATCH
END
GO

-- prd_CerrarOrden: cierra una orden cuando ya tiene una intervencion documentada.
CREATE OR ALTER PROCEDURE dbo.prd_CerrarOrden @IdOrden INT,@IdTecnico INT
WITH EXECUTE AS OWNER AS
BEGIN
 SET NOCOUNT ON;
 BEGIN TRY
  BEGIN TRAN;
  IF NOT EXISTS (SELECT 1 FROM dbo.Ordenes WHERE IdOrden=@IdOrden
                 AND IdTecnico=@IdTecnico AND Estado IN ('Abierta','Asignada'))
    THROW 50005,'Orden no asignada a este tecnico',1;
  IF NOT EXISTS (SELECT 1 FROM dbo.Intervenciones i
                 JOIN dbo.IntervencionesNotas n ON n.IdIntervencion=i.IdIntervencion
                 WHERE i.IdOrden=@IdOrden AND n.Diagnostico IS NOT NULL)
    THROW 50006,'El cierre requiere intervencion documentada',1;
  UPDATE dbo.Ordenes SET Estado='Cerrada',Cierre=GETDATE() WHERE IdOrden=@IdOrden;
  COMMIT;
 END TRY
 BEGIN CATCH
  IF @@TRANCOUNT > 0 ROLLBACK;
  INSERT INTO dbo.LogErrores (Origen,NumeroError,Mensaje,Usuario,IdOrden)
  VALUES (ERROR_PROCEDURE(),ERROR_NUMBER(),ERROR_MESSAGE(),ORIGINAL_LOGIN(),@IdOrden);
  THROW;
 END CATCH
END
GO

-- prd_DocumentarIntervencion: inserta la intervencion y guarda diagnostico y nota cifrados.
CREATE OR ALTER PROCEDURE dbo.prd_DocumentarIntervencion
 @IdOrden INT,@Diagnostico NVARCHAR(4000),@NotaTecnica NVARCHAR(4000),@IdIntervencion INT OUTPUT
WITH EXECUTE AS OWNER AS
BEGIN
 SET NOCOUNT ON;
 IF @Diagnostico IS NULL OR LTRIM(@Diagnostico)='' THROW 50011,'Falta diagnostico',1;
 INSERT INTO dbo.Intervenciones (IdOrden,Fecha) VALUES (@IdOrden,GETDATE());
 SELECT @IdIntervencion = MAX(IdIntervencion) FROM dbo.Intervenciones WHERE IdOrden = @IdOrden;
 OPEN SYMMETRIC KEY SimKey_Mantenimiento DECRYPTION BY CERTIFICATE Cert_Mantenimiento;
 INSERT INTO dbo.IntervencionesNotas VALUES
  (@IdIntervencion,
   EncryptByKey(Key_GUID('SimKey_Mantenimiento'),CONVERT(VARBINARY(8000),@Diagnostico)),
   EncryptByKey(Key_GUID('SimKey_Mantenimiento'),CONVERT(VARBINARY(8000),@NotaTecnica)));
 CLOSE SYMMETRIC KEY SimKey_Mantenimiento;
END
GO

-- prd_DescontarRepuesto: descuenta existencia; si no hay stock suficiente lanza el error 50013.
CREATE OR ALTER PROCEDURE dbo.prd_DescontarRepuesto
 @IdIntervencion INT,@IdRepuesto INT,@Cantidad INT
WITH EXECUTE AS OWNER AS
BEGIN
 SET NOCOUNT ON;
 IF @Cantidad<=0 THROW 50014,'Cantidad debe ser positiva',1;
 UPDATE dbo.Repuestos SET Existencia=Existencia-@Cantidad
 WHERE IdRepuesto=@IdRepuesto AND Existencia>=@Cantidad;
 IF @@ROWCOUNT<>1 THROW 50013,'Falta repuesto: se revierte todo',1;
 INSERT INTO dbo.Consumos (IdIntervencion,IdRepuesto,Cantidad)
 VALUES (@IdIntervencion,@IdRepuesto,@Cantidad);
END
GO

-- prd_RegistrarIntervencion: coordina intervencion, consumo y cierre dentro de una sola transaccion.
CREATE OR ALTER PROCEDURE dbo.prd_RegistrarIntervencion
 @IdOrden INT,@IdTecnico INT,@Diagnostico NVARCHAR(4000),@NotaTecnica NVARCHAR(4000),
 @IdRepuesto INT,@Cantidad INT
WITH EXECUTE AS OWNER AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @IdIntervencion INT;
 BEGIN TRY
  BEGIN TRAN;
  IF NOT EXISTS (SELECT 1 FROM dbo.Ordenes WHERE IdOrden=@IdOrden
                 AND IdTecnico=@IdTecnico AND Estado IN ('Abierta','Asignada'))
    THROW 50010,'Orden no asignada a este tecnico',1;
  EXEC dbo.prd_DocumentarIntervencion @IdOrden,@Diagnostico,@NotaTecnica,@IdIntervencion OUTPUT;
  EXEC dbo.prd_DescontarRepuesto @IdIntervencion,@IdRepuesto,@Cantidad;
  UPDATE dbo.Ordenes SET Estado='Cerrada',Cierre=GETDATE() WHERE IdOrden=@IdOrden;
  COMMIT;
 END TRY
 BEGIN CATCH
  CLOSE ALL SYMMETRIC KEYS;
  IF @@TRANCOUNT > 0 ROLLBACK;
  INSERT INTO dbo.LogErrores (Origen,NumeroError,Mensaje,Usuario,IdOrden)
  VALUES (ERROR_PROCEDURE(),ERROR_NUMBER(),ERROR_MESSAGE(),ORIGINAL_LOGIN(),@IdOrden);
  THROW;
 END CATCH
END
GO

/* ============================== 7. VISTAS Y REPORTES ============================== */
-- v_HistorialEquipos: historial con prioridad (CASE), joins y conteo de fallas con DENSE_RANK.
CREATE OR ALTER VIEW dbo.v_HistorialEquipos AS
WITH Fallas AS (SELECT IdEquipo,COUNT(*) AS Total FROM dbo.Ordenes GROUP BY IdEquipo)
SELECT e.IdEquipo,e.Codigo,a.Nombre AS Area,o.Folio,o.Apertura,o.Estado,
 CASE o.Prioridad WHEN 1 THEN 'Baja' WHEN 2 THEN 'Media' WHEN 3 THEN 'Alta' END AS PrioridadTexto,
 f.Total,
 -- DENSE_RANK: la misma cantidad de fallas recibe el mismo puesto sin saltos (1,1,2,3).
 DENSE_RANK() OVER (ORDER BY f.Total DESC) AS RankFallas
FROM dbo.Equipos e
JOIN dbo.Areas a ON a.IdArea=e.IdArea
JOIN dbo.Ordenes o ON o.IdEquipo=e.IdEquipo
JOIN Fallas f ON f.IdEquipo=e.IdEquipo;
GO

-- prd_HistorialEquipo: devuelve el historial de un equipo especifico.
CREATE OR ALTER PROCEDURE dbo.prd_HistorialEquipo @IdEquipo INT AS
BEGIN
 SET NOCOUNT ON;
 SELECT * FROM dbo.v_HistorialEquipos WHERE IdEquipo=@IdEquipo ORDER BY Apertura DESC;
END
GO

-- v_TableroOrdenes: vista de ordenes para tablero de supervisor y administrador.
CREATE OR ALTER VIEW dbo.v_TableroOrdenes AS
SELECT o.IdOrden,o.Folio,e.Codigo,a.Nombre AS Area,t.Nombre AS Tecnico,
       o.Apertura,o.Estado,
       CASE o.Prioridad WHEN 1 THEN 'Baja' WHEN 2 THEN 'Media' ELSE 'Alta' END AS Prioridad
FROM dbo.Ordenes o
JOIN dbo.Equipos e ON e.IdEquipo=o.IdEquipo
JOIN dbo.Areas a ON a.IdArea=e.IdArea
LEFT JOIN dbo.Tecnicos t ON t.IdTecnico=o.IdTecnico;
GO

-- prd_ReporteFallasArea: reporte PIVOT de ordenes cerradas por area (columnas) y mes (filas).
CREATE OR ALTER PROCEDURE dbo.prd_ReporteFallasArea AS
BEGIN
 SET NOCOUNT ON;
 SELECT Mes,
        ISNULL([Mantenimiento Industrial],0) AS [Mantenimiento Industrial],
        ISNULL([Control de Calidad],0) AS [Control de Calidad]
 FROM
 -- CONVERT 120 produce 'yyyy-mm-dd...'; CHAR(7) conserva solo 'yyyy-mm'.
 (SELECT CONVERT(CHAR(7),o.Cierre,120) AS Mes, a.Nombre AS Area, o.IdOrden
  FROM dbo.Ordenes o
  JOIN dbo.Equipos e ON e.IdEquipo=o.IdEquipo
  JOIN dbo.Areas a ON a.IdArea=e.IdArea
  WHERE o.Estado='Cerrada' AND o.Cierre IS NOT NULL) AS src
 PIVOT (COUNT(IdOrden) FOR Area IN ([Mantenimiento Industrial],[Control de Calidad])) AS p
 ORDER BY Mes;
END
GO

/* ============================== 8. SEGURIDAD Y CIFRADO ============================== */
-- Llave maestra: protege la jerarquia de cifrado de la base.
CREATE MASTER KEY ENCRYPTION BY PASSWORD = 'Mantenimiento2026!Fuerte';
-- Certificado: protege la llave simetrica.
CREATE CERTIFICATE Cert_Mantenimiento WITH SUBJECT = 'Notas tecnicas', EXPIRY_DATE = '2030-12-31';
-- Llave simetrica: cifra las notas tecnicas con AES_256.
CREATE SYMMETRIC KEY SimKey_Mantenimiento WITH ALGORITHM = AES_256
 ENCRYPTION BY CERTIFICATE Cert_Mantenimiento;
GO

-- Roles de base de datos del proyecto.
CREATE ROLE RolAdministrador;
CREATE ROLE RolSupervisor;
CREATE ROLE RolTecnico;

-- Logins de SQL Server: se crean solo si no existen.
IF NOT EXISTS (SELECT 1 FROM sys.server_principals WHERE name=N'LoginAdmin')
 EXEC(N'CREATE LOGIN LoginAdmin WITH PASSWORD=''Admin2026!Fuerte'',CHECK_POLICY=OFF');
IF NOT EXISTS (SELECT 1 FROM sys.server_principals WHERE name=N'LoginSupervisor')
 EXEC(N'CREATE LOGIN LoginSupervisor WITH PASSWORD=''Supervisor2026!Fuerte'',CHECK_POLICY=OFF');
IF NOT EXISTS (SELECT 1 FROM sys.server_principals WHERE name=N'LoginTecnico')
 EXEC(N'CREATE LOGIN LoginTecnico WITH PASSWORD=''Tecnico2026!Fuerte'',CHECK_POLICY=OFF');
IF NOT EXISTS (SELECT 1 FROM sys.server_principals WHERE name=N'LoginInvitado')
 EXEC(N'CREATE LOGIN LoginInvitado WITH PASSWORD=''Invitado2026!Fuerte'',CHECK_POLICY=OFF');
GO

-- Usuarios de base de datos asociados a cada login.
CREATE USER UsuarioAdmin FOR LOGIN LoginAdmin;
CREATE USER UsuarioSupervisor FOR LOGIN LoginSupervisor;
CREATE USER UsuarioTecnico FOR LOGIN LoginTecnico;
CREATE USER UsuarioInvitado FOR LOGIN LoginInvitado;

-- Asignacion de usuarios a roles.
ALTER ROLE RolAdministrador ADD MEMBER UsuarioAdmin;
ALTER ROLE RolSupervisor ADD MEMBER UsuarioSupervisor;
ALTER ROLE RolTecnico ADD MEMBER UsuarioTecnico;
GO

-- v_MisOrdenes: filtra por SESSION_CONTEXT(N'IdTecnico'), valor establecido por la aplicacion web.
CREATE OR ALTER VIEW dbo.v_MisOrdenes AS
SELECT o.IdOrden,o.Folio,o.IdEquipo,o.Estado,o.Apertura,o.Prioridad
FROM dbo.Ordenes o
WHERE o.IdTecnico = TRY_CONVERT(INT,SESSION_CONTEXT(N'IdTecnico'));
GO

-- prd_LeerNotas: descifra notas; su ejecucion esta permitida para el rol supervisor.
CREATE OR ALTER PROCEDURE dbo.prd_LeerNotas @IdIntervencion INT
WITH EXECUTE AS OWNER AS
BEGIN
 SET NOCOUNT ON;
 OPEN SYMMETRIC KEY SimKey_Mantenimiento DECRYPTION BY CERTIFICATE Cert_Mantenimiento;
 SELECT IdIntervencion,
        CONVERT(NVARCHAR(4000),DecryptByKey(Diagnostico)) AS Diagnostico,
        CONVERT(NVARCHAR(4000),DecryptByKey(NotaTecnica)) AS NotaTecnica
 FROM dbo.IntervencionesNotas WHERE IdIntervencion=@IdIntervencion;
 CLOSE SYMMETRIC KEY SimKey_Mantenimiento;
END
GO

-- Rol administrador: control total sobre la base de datos.
GRANT CONTROL ON DATABASE::ProyectoGestionBasesDeDatos TO RolAdministrador;
-- Roles supervisor y tecnico: lectura sobre catalogos.
GRANT SELECT ON dbo.Areas TO RolSupervisor,RolTecnico;
GRANT SELECT ON dbo.Equipos TO RolSupervisor,RolTecnico;
GRANT SELECT ON dbo.Repuestos TO RolSupervisor,RolTecnico;
GRANT SELECT ON dbo.Tecnicos TO RolSupervisor;
-- Rol supervisor: acceso a tablero e historial.
GRANT SELECT ON dbo.v_TableroOrdenes TO RolSupervisor;
GRANT SELECT ON dbo.v_HistorialEquipos TO RolSupervisor,RolTecnico;
-- Rol tecnico: acceso a la vista de sus ordenes.
GRANT SELECT ON dbo.v_MisOrdenes TO RolTecnico;
-- Rol supervisor: permisos para abrir y asignar ordenes.
GRANT EXECUTE ON dbo.prd_AbrirOrden TO RolSupervisor;
GRANT EXECUTE ON dbo.prd_AsignarTecnico TO RolSupervisor;
-- Reportes: disponibles para supervisor y administrador.
GRANT EXECUTE ON dbo.prd_ReporteFallasArea TO RolSupervisor,RolAdministrador;
-- Historial: disponible para supervisor y tecnico.
GRANT EXECUTE ON dbo.prd_HistorialEquipo TO RolSupervisor,RolTecnico;
-- Rol tecnico: permisos para cerrar y registrar intervenciones.
GRANT EXECUTE ON dbo.prd_CerrarOrden TO RolTecnico;
GRANT EXECUTE ON dbo.prd_RegistrarIntervencion TO RolTecnico;
-- El descifrado de notas queda restringido al rol supervisor.
GRANT EXECUTE ON dbo.prd_LeerNotas TO RolSupervisor;
GO

-- Cifra las notas de ejemplo con la llave simetrica.
OPEN SYMMETRIC KEY SimKey_Mantenimiento DECRYPTION BY CERTIFICATE Cert_Mantenimiento;
UPDATE dbo.IntervencionesNotas SET
 Diagnostico=EncryptByKey(Key_GUID('SimKey_Mantenimiento'),CONVERT(VARBINARY(8000),N'Desgaste en rodamiento')),
 NotaTecnica=EncryptByKey(Key_GUID('SimKey_Mantenimiento'),CONVERT(VARBINARY(8000),N'Rodamiento 6205 reemplazado'))
WHERE IdIntervencion=1;
UPDATE dbo.IntervencionesNotas SET
 Diagnostico=EncryptByKey(Key_GUID('SimKey_Mantenimiento'),CONVERT(VARBINARY(8000),N'Deriva en sensor termico')),
 NotaTecnica=EncryptByKey(Key_GUID('SimKey_Mantenimiento'),CONVERT(VARBINARY(8000),N'Pendiente calibracion'))
WHERE IdIntervencion=2;
CLOSE SYMMETRIC KEY SimKey_Mantenimiento;
GO

-- Verificacion: la nota se almacena cifrada (VARBINARY).
SELECT * FROM dbo.IntervencionesNotas;
-- Verificacion: el rol supervisor puede descifrar notas.
EXECUTE AS USER='UsuarioSupervisor'; EXEC dbo.prd_LeerNotas 1; REVERT;
GO
-- Verificacion: el rol tecnico recibe error 229 al intentar descifrar.
EXECUTE AS USER='UsuarioTecnico';
BEGIN TRY EXEC dbo.prd_LeerNotas 1; END TRY
BEGIN CATCH SELECT ERROR_NUMBER() AS Error, ERROR_MESSAGE() AS Mensaje; END CATCH
REVERT;
GO
-- Verificacion: un usuario invitado recibe error 229 al intentar registrar una intervencion.
EXECUTE AS USER='UsuarioInvitado';
BEGIN TRY EXEC dbo.prd_RegistrarIntervencion 1,1,N'Prueba',N'Prueba',1,1; END TRY
BEGIN CATCH SELECT ERROR_NUMBER() AS Error, ERROR_MESSAGE() AS Mensaje; END CATCH
REVERT;
GO

/* ============================== 9. CASO DE ACEPTACION ============================== */
-- Prepara existencia de 3 piezas para el caso de aceptacion.
UPDATE dbo.Repuestos SET Existencia = 3 WHERE IdRepuesto = 1;

-- Abre y asigna dos ordenes al tecnico 1 para la prueba.
DECLARE @A INT, @B INT;
EXEC dbo.prd_AbrirOrden 1, 3, @A OUTPUT;
EXEC dbo.prd_AbrirOrden 1, 3, @B OUTPUT;
EXEC dbo.prd_AsignarTecnico @A, 1;
EXEC dbo.prd_AsignarTecnico @B, 1;

-- Operacion 1: con stock disponible consume 2 piezas y confirma la transaccion.
EXEC dbo.prd_RegistrarIntervencion @A, 1, N'Rodamiento desgastado',
     N'Se consumen 2 de 3', 1, 2;
SELECT Existencia AS 'Tras la primera' FROM dbo.Repuestos WHERE IdRepuesto = 1;

-- Operacion 2: solicita 2 piezas cuando solo queda 1; se espera error 50013 y ROLLBACK.
BEGIN TRY
    EXEC dbo.prd_RegistrarIntervencion @B, 1, N'Segunda falla',
         N'Pide 2 cuando queda 1', 1, 2;
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS NumeroError, ERROR_MESSAGE() AS Mensaje;
END CATCH

-- Consultas de comprobacion final del caso.
SELECT Existencia AS 'Final (debe ser 1)' FROM dbo.Repuestos WHERE IdRepuesto = 1;
SELECT IdOrden, Estado FROM dbo.Ordenes WHERE IdOrden IN (@A, @B);
SELECT NumeroError, Mensaje, Usuario, IdOrden FROM dbo.LogErrores WHERE NumeroError = 50013;
SELECT 'UPDATE' AS Operacion, ValoresAnteriores, ValoresNuevos
FROM dbo.AuditoriaRepuestosUpdate
WHERE IdRepuesto = 1 AND ValoresNuevos LIKE '%Existencia=1%';
GO
