-- phpMyAdmin SQL Dump
-- version 5.2.1
-- https://www.phpmyadmin.net/
--
-- Servidor: 127.0.0.1
-- Tiempo de generación: 05-06-2026 a las 01:33:56
-- Versión del servidor: 10.4.32-MariaDB
-- Versión de PHP: 8.2.12

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- Base de datos: `smartgym`
--

DELIMITER $$
--
-- Procedimientos
--
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_agendar_reserva` (IN `p_id_cliente` INT, IN `p_id_entrenador` INT, IN `p_fecha` DATE, IN `p_turno` INT, IN `p_comentario` VARCHAR(255), OUT `p_resultado` VARCHAR(100))   BEGIN
    DECLARE v_existe INT DEFAULT 0;
    DECLARE v_entrenador_valido INT DEFAULT 0;
    DECLARE v_cliente_valido INT DEFAULT 0;
    DECLARE v_hora_inicio TIME;
    DECLARE v_hora_fin TIME;
    
    -- Asignar horario según el turno
    IF p_turno = 1 THEN
        SET v_hora_inicio = '08:00:00';
        SET v_hora_fin = '10:00:00';
    ELSEIF p_turno = 2 THEN
        SET v_hora_inicio = '10:00:00';
        SET v_hora_fin = '12:00:00';
    ELSEIF p_turno = 3 THEN
        SET v_hora_inicio = '14:00:00';
        SET v_hora_fin = '16:00:00';
    ELSEIF p_turno = 4 THEN
        SET v_hora_inicio = '16:00:00';
        SET v_hora_fin = '18:00:00';
    ELSE
        SET p_resultado = 'ERROR: Turno invalido (use 1,2,3 o 4)';
    END IF;
    
    -- Solo continuar si el turno es valido
    IF p_turno >= 1 AND p_turno <= 4 THEN
    
        -- Verificar si el cliente existe
        SELECT COUNT(*) INTO v_cliente_valido FROM clientes WHERE id_cliente = p_id_cliente;
        
        -- Verificar si el entrenador existe
        SELECT COUNT(*) INTO v_entrenador_valido FROM entrenadores WHERE id_entrenador = p_id_entrenador;
        
        IF v_cliente_valido = 0 THEN
            SET p_resultado = 'ERROR: Cliente no existe';
        ELSEIF v_entrenador_valido = 0 THEN
            SET p_resultado = 'ERROR: Entrenador no existe';
        ELSE
            -- Verificar si el entrenador ya tiene reserva en ese turno y fecha
            SELECT COUNT(*) INTO v_existe
            FROM reservas
            WHERE id_entrenador = p_id_entrenador
            AND fecha = p_fecha
            AND hora_inicio = v_hora_inicio;
            
            IF v_existe > 0 THEN
                SET p_resultado = CONCAT('ERROR: Entrenador ya tiene reserva en turno ', p_turno);
            ELSE
                -- Verificar si el cliente ya tiene reserva en ese turno y fecha
                SELECT COUNT(*) INTO v_existe
                FROM reservas
                WHERE id_cliente = p_id_cliente
                AND fecha = p_fecha
                AND hora_inicio = v_hora_inicio;
                
                IF v_existe > 0 THEN
                    SET p_resultado = CONCAT('ERROR: Cliente ya tiene reserva en turno ', p_turno);
                ELSE
                    -- Insertar la reserva
                    INSERT INTO reservas (id_cliente, id_entrenador, fecha, hora_inicio, hora_fin, comentario)
                    VALUES (p_id_cliente, p_id_entrenador, p_fecha, v_hora_inicio, v_hora_fin, p_comentario);
                    
                    SET p_resultado = CONCAT('EXITO: Reserva agendada para turno ', p_turno, ' (', v_hora_inicio, ' - ', v_hora_fin, ')');
                END IF;
            END IF;
        END IF;
    END IF;
END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_clientes_sin_reserva` ()   BEGIN
    SELECT 
        c.id_cliente,
        c.nombre,
        c.edad,
        c.correo,
        'SIN RESERVAS' AS estado
    FROM clientes c
    LEFT JOIN reservas r ON c.id_cliente = r.id_cliente
    WHERE r.id_reserva IS NULL
    ORDER BY c.nombre;
END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_disponibilidad_entrenador` (IN `p_id_entrenador` INT, IN `p_fecha` DATE)   BEGIN
    SELECT 
        CASE 
            WHEN r.hora_inicio = '08:00:00' THEN 'Turno 1 (08:00-10:00)'
            WHEN r.hora_inicio = '10:00:00' THEN 'Turno 2 (10:00-12:00)'
            WHEN r.hora_inicio = '14:00:00' THEN 'Turno 3 (14:00-16:00)'
            WHEN r.hora_inicio = '16:00:00' THEN 'Turno 4 (16:00-18:00)'
        END AS turno,
        r.hora_inicio,
        r.hora_fin,
        c.nombre AS cliente
    FROM reservas r
    JOIN clientes c ON r.id_cliente = c.id_cliente
    WHERE r.id_entrenador = p_id_entrenador
    AND r.fecha = p_fecha
    ORDER BY r.hora_inicio;
END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_horarios_disponibles` (IN `p_id_entrenador` INT, IN `p_fecha` DATE)   BEGIN
    -- Crear tabla temporal con los 4 turnos
    DROP TEMPORARY TABLE IF EXISTS temp_turnos;
    CREATE TEMPORARY TABLE temp_turnos (
        turno INT,
        hora_inicio TIME,
        hora_fin TIME,
        disponible BOOLEAN DEFAULT TRUE
    );
    
    INSERT INTO temp_turnos (turno, hora_inicio, hora_fin) VALUES
    (1, '08:00:00', '10:00:00'),
    (2, '10:00:00', '12:00:00'),
    (3, '14:00:00', '16:00:00'),
    (4, '16:00:00', '18:00:00');
    
    -- Marcar turnos ocupados
    UPDATE temp_turnos t
    SET t.disponible = FALSE
    WHERE EXISTS (
        SELECT 1 FROM reservas r
        WHERE r.id_entrenador = p_id_entrenador
        AND r.fecha = p_fecha
        AND r.hora_inicio = t.hora_inicio
    );
    
    -- Mostrar disponibilidad
    SELECT 
        turno,
        hora_inicio,
        hora_fin,
        CASE WHEN disponible = TRUE THEN 'DISPONIBLE' ELSE 'OCUPADO' END AS estado
    FROM temp_turnos
    ORDER BY turno;
    
    DROP TEMPORARY TABLE temp_turnos;
END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_reporte_mensual` (IN `p_anio` INT, IN `p_mes` INT)   BEGIN
    SELECT 
        e.nombre AS entrenador,
        COUNT(r.id_reserva) AS total_reservas,
        COUNT(DISTINCT r.id_cliente) AS clientes_atendidos,
        SUM(TIMESTAMPDIFF(HOUR, r.hora_inicio, r.hora_fin)) AS horas_totales
    FROM reservas r
    JOIN entrenadores e ON r.id_entrenador = e.id_entrenador
    WHERE YEAR(r.fecha) = p_anio AND MONTH(r.fecha) = p_mes
    GROUP BY e.id_entrenador, e.nombre
    ORDER BY total_reservas DESC;
END$$

--
-- Funciones
--
CREATE DEFINER=`root`@`localhost` FUNCTION `fn_horas_ocupadas` (`p_id_entrenador` INT, `p_fecha` DATE) RETURNS INT(11) DETERMINISTIC BEGIN
    DECLARE total_horas INT;
    
    SELECT SUM(TIMESTAMPDIFF(HOUR, hora_inicio, hora_fin)) INTO total_horas
    FROM reservas
    WHERE id_entrenador = p_id_entrenador 
    AND fecha = p_fecha;
    
    RETURN IFNULL(total_horas, 0);
END$$

CREATE DEFINER=`root`@`localhost` FUNCTION `fn_total_reservas_cliente` (`p_id_cliente` INT) RETURNS INT(11) DETERMINISTIC BEGIN
    DECLARE total INT;
    
    SELECT COUNT(*) INTO total
    FROM reservas
    WHERE id_cliente = p_id_cliente;
    
    RETURN IFNULL(total, 0);
END$$

DELIMITER ;

-- --------------------------------------------------------

--
-- Estructura de tabla para la tabla `clientes`
--

CREATE TABLE `clientes` (
  `id_cliente` int(11) NOT NULL,
  `nombre` varchar(100) NOT NULL,
  `edad` int(11) NOT NULL,
  `correo` varchar(100) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Volcado de datos para la tabla `clientes`
--

INSERT INTO `clientes` (`id_cliente`, `nombre`, `edad`, `correo`) VALUES
(15, 'Fiorella Mendez', 35, 'fmendez@hotmail.com'),
(16, 'Lenin Campos', 33, 'lcampos@hotmail.com'),
(17, 'marcos Campos', 23, 'mcampos@hotmail.com'),
(18, 'marleny Zurita', 23, 'mzurita@hotmail.com'),
(19, 'Sophia', 20, 'sramirez@gmail.com'),
(20, 'Antonia Torres', 29, 'atorres@gmail.com'),
(21, 'Florencio Lopez', 33, 'flopez@hotmail.com'),
(22, 'Sammy Campos', 38, 'scampos@outlook.com');

-- --------------------------------------------------------

--
-- Estructura de tabla para la tabla `entrenadores`
--

CREATE TABLE `entrenadores` (
  `id_entrenador` int(11) NOT NULL,
  `nombre` varchar(100) NOT NULL,
  `edad` int(11) NOT NULL,
  `correo` varchar(100) NOT NULL,
  `especialidad` varchar(50) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Volcado de datos para la tabla `entrenadores`
--

INSERT INTO `entrenadores` (`id_entrenador`, `nombre`, `edad`, `correo`, `especialidad`) VALUES
(1, 'Victor Avalos', 32, 'victorct@smartgym.com', 'Cardio'),
(2, 'Marisol Abanto', 24, 'maricris@smartgym.com', 'Baile'),
(3, 'Pedro Carrasco', 20, 'phuaman@smartgym.com', 'Cardio'),
(4, 'Mari Ore', 20, 'more@smartgym.com', 'cardio'),
(6, 'Marcelo Gallardo', 32, 'mgallardo@smartgym.com', 'Hipertrofia'),
(7, 'Victor Muñoz', 25, 'vmuñoz@smartgym.com', 'Pérdida de Peso'),
(8, 'Rubi Acosta', 23, 'rcosta@smartgym.com', 'CrossFit');

-- --------------------------------------------------------

--
-- Estructura de tabla para la tabla `reservas`
--

CREATE TABLE `reservas` (
  `id_reserva` int(11) NOT NULL,
  `id_cliente` int(11) NOT NULL,
  `id_entrenador` int(11) NOT NULL,
  `fecha` date NOT NULL,
  `hora_inicio` time NOT NULL,
  `hora_fin` time NOT NULL,
  `comentario` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Volcado de datos para la tabla `reservas`
--

INSERT INTO `reservas` (`id_reserva`, `id_cliente`, `id_entrenador`, `fecha`, `hora_inicio`, `hora_fin`, `comentario`) VALUES
(5, 15, 1, '2025-12-20', '10:00:00', '12:00:00', 'Primera sesion del cliente'),
(6, 16, 4, '2025-12-20', '14:00:00', '16:00:00', 'primera sesion'),
(8, 18, 3, '2025-12-25', '08:00:00', '10:00:00', 'ninguno'),
(11, 17, 4, '2025-12-29', '14:00:00', '16:00:00', 'ninguna'),
(13, 16, 4, '2026-06-04', '16:00:00', '18:00:00', 'Primera sesion, Cliente nuevo'),
(14, 16, 4, '2025-12-30', '10:00:00', '12:00:00', 'Clase de prueba'),
(15, 15, 1, '2025-12-30', '10:00:00', '12:00:00', 'Clase de prueba'),
(16, 21, 8, '2026-06-04', '14:00:00', '16:00:00', 'Perdida de Peso'),
(17, 20, 7, '2026-06-05', '16:00:00', '18:00:00', 'Sesion Nueva');

--
-- Índices para tablas volcadas
--

--
-- Indices de la tabla `clientes`
--
ALTER TABLE `clientes`
  ADD PRIMARY KEY (`id_cliente`);

--
-- Indices de la tabla `entrenadores`
--
ALTER TABLE `entrenadores`
  ADD PRIMARY KEY (`id_entrenador`);

--
-- Indices de la tabla `reservas`
--
ALTER TABLE `reservas`
  ADD PRIMARY KEY (`id_reserva`),
  ADD KEY `id_cliente` (`id_cliente`),
  ADD KEY `id_entrenador` (`id_entrenador`);

--
-- AUTO_INCREMENT de las tablas volcadas
--

--
-- AUTO_INCREMENT de la tabla `clientes`
--
ALTER TABLE `clientes`
  MODIFY `id_cliente` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=23;

--
-- AUTO_INCREMENT de la tabla `entrenadores`
--
ALTER TABLE `entrenadores`
  MODIFY `id_entrenador` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=9;

--
-- AUTO_INCREMENT de la tabla `reservas`
--
ALTER TABLE `reservas`
  MODIFY `id_reserva` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=18;

--
-- Restricciones para tablas volcadas
--

--
-- Filtros para la tabla `reservas`
--
ALTER TABLE `reservas`
  ADD CONSTRAINT `reservas_ibfk_1` FOREIGN KEY (`id_cliente`) REFERENCES `clientes` (`id_cliente`) ON DELETE CASCADE ON UPDATE CASCADE,
  ADD CONSTRAINT `reservas_ibfk_2` FOREIGN KEY (`id_entrenador`) REFERENCES `entrenadores` (`id_entrenador`) ON DELETE CASCADE ON UPDATE CASCADE;
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
