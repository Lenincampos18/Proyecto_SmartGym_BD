-- Crear base de datos del Data Warehouse
CREATE DATABASE IF NOT EXISTS smartgym_dw;
USE smartgym_dw;


-- Configurar idioma español para nombres de meses y días
SET lc_time_names = 'es_ES';

-- Usar la base de datos
USE smartgym_dw;

-- Creamos dimensión cliente
CREATE TABLE dim_cliente (
    id_cliente INT PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    edad INT NOT NULL,
    correo VARCHAR(100) NOT NULL
);

-- Creamos dimensión entrenador
CREATE TABLE dim_entrenador (
    id_entrenador INT PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    edad INT NOT NULL,
    especialidad VARCHAR(50) NOT NULL
);

-- Creamos dimensión tiempo
CREATE TABLE dim_tiempo (
    id_tiempo INT PRIMARY KEY,
    fecha DATE NOT NULL,
    anio INT NOT NULL,
    mes INT NOT NULL,
    mes_nombre VARCHAR(20) NOT NULL,
    trimestre INT NOT NULL,
    dia INT NOT NULL,
    dia_nombre VARCHAR(20) NOT NULL,
    turno INT,
    hora_inicio TIME,
    hora_fin TIME,
    es_fin_semana BOOLEAN
);

-- Creamos tabla de hechos con sus claves foráneas
CREATE TABLE hecho_reservas (
    id_hecho INT AUTO_INCREMENT PRIMARY KEY,
    id_cliente INT NOT NULL,
    id_entrenador INT NOT NULL,
    id_tiempo INT NOT NULL,
    duracion_horas INT NOT NULL,
    comentario VARCHAR(255),
    FOREIGN KEY (id_cliente) REFERENCES dim_cliente(id_cliente),
    FOREIGN KEY (id_entrenador) REFERENCES dim_entrenador(id_entrenador),
    FOREIGN KEY (id_tiempo) REFERENCES dim_tiempo(id_tiempo)
);