-- Crear base de datos del Data Warehouse si no existe
IF NOT EXISTS (SELECT * FROM sys.databases WHERE name = 'smartgym_dw')
BEGIN
    CREATE DATABASE smartgym_dw;
END;
GO

USE smartgym_dw;
GO

-- Creamos dimensión cliente
CREATE TABLE dim_cliente (
    id_cliente INT PRIMARY KEY,
    nombre NVARCHAR(100) NOT NULL,
    edad INT NOT NULL,
    correo NVARCHAR(100) NOT NULL
);

-- Creamos dimensión entrenador
CREATE TABLE dim_entrenador (
    id_entrenador INT PRIMARY KEY,
    nombre NVARCHAR(100) NOT NULL,
    edad INT NOT NULL,
    especialidad NVARCHAR(50) NOT NULL
);

-- Creamos dimensión tiempo
CREATE TABLE dim_tiempo (
    id_tiempo INT PRIMARY KEY,
    fecha DATE NOT NULL,
    anio INT NOT NULL,
    mes INT NOT NULL,
    mes_nombre NVARCHAR(20) NOT NULL,
    trimestre INT NOT NULL,
    dia INT NOT NULL,
    dia_nombre NVARCHAR(20) NOT NULL,
    turno INT,
    hora_inicio TIME,
    hora_fin TIME,
    es_fin_semana BIT -- En SQL Server se usa BIT en lugar de BOOLEAN (1 = True, 0 = False)
);

-- Creamos tabla de hechos con sus claves foráneas
CREATE TABLE hecho_reservas (
    id_hecho INT IDENTITY(1,1) PRIMARY KEY, -- Se cambia AUTO_INCREMENT por IDENTITY(1,1)
    id_cliente INT NOT NULL,
    id_entrenador INT NOT NULL,
    id_tiempo INT NOT NULL,
    duracion_horas INT NOT NULL,
    comentario NVARCHAR(255),
    CONSTRAINT FK_hecho_reservas_cliente FOREIGN KEY (id_cliente) REFERENCES dim_cliente(id_cliente),
    CONSTRAINT FK_hecho_reservas_entrenador FOREIGN KEY (id_entrenador) REFERENCES dim_entrenador(id_entrenador),
    CONSTRAINT FK_hecho_reservas_tiempo FOREIGN KEY (id_tiempo) REFERENCES dim_tiempo(id_tiempo)
);
GO