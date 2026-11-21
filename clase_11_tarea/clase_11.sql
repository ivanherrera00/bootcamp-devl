CREATE DATABASE Veterinaria

CREATE TABLE duenos (
    id_dueno INTEGER PRIMARY KEY,
    nombre VARCHAR(50) NOT NULL,                
    apellido VARCHAR(50) NOT NULL,                 
    dni VARCHAR(15) NOT NULL UNIQUE,
    telefono VARCHAR(50),
    email VARCHAR(100),
    fecha_registro DATE NOT NULL DEFAULT CURRENT_DATE
);

CREATE TABLE mascotas (
    id_mascota INTEGER PRIMARY KEY,
    id_dueno INTEGER NOT NULL,
    nombre VARCHAR(50) NOT NULL,
    especie VARCHAR(20) NOT NULL CHECK (especie IN ('Perro', 'Gato', 'Ave', 'Conejo', 'Otro')),
    raza VARCHAR(50),
    fecha_nacimiento DATE,
    peso_kg  NUMERIC(5,2),
    
    -- Relación 1:N -> un dueño puede tener varias mascotas
    CONSTRAINT fk_mascotas_duenos
        FOREIGN KEY (id_dueno) REFERENCES duenos (id_dueno)
);

CREATE TABLE historias_clinicas (
    id_historia INTEGER PRIMARY KEY,
    id_mascota INTEGER NOT NULL UNIQUE,        
    fecha_apertura DATE NOT NULL DEFAULT CURRENT_DATE,
    grupo_sanguineo VARCHAR(10),
    alergias TEXT,
    observaciones TEXT,

    -- Relación 1:1 -> cada mascota tiene una sola historia clínica
    CONSTRAINT fk_historias_mascotas
        FOREIGN KEY (id_mascota) REFERENCES mascotas (id_mascota)
);

CREATE TABLE citas (
    id_cita INTEGER PRIMARY KEY,
    id_mascota INTEGER NOT NULL,
    fecha_hora DATE NOT NULL,
    motivo VARCHAR(150) NOT NULL,
    estado VARCHAR(15) NOT NULL,

    -- Relación 1:N -> una mascota puede tener muchas citas
    CONSTRAINT fk_citas_mascotas
        FOREIGN KEY (id_mascota) REFERENCES mascotas (id_mascota)
);

CREATE TABLE tratamientos (
    id_tratamiento INTEGER PRIMARY KEY,
    nombre VARCHAR(80) NOT NULL,
    descripcion TEXT,
    costo NUMERIC(10,2) NOT NULL
);

CREATE TABLE cita_tratamiento (
    id_cita INTEGER NOT NULL,
    id_tratamiento INTEGER NOT NULL,
    cantidad INTEGER NOT NULL,
    observaciones  VARCHAR(200),
    PRIMARY KEY (id_cita, id_tratamiento),

    -- Relación N:N (parte 1) -> una cita puede incluir varios tratamientos
    CONSTRAINT fk_ct_citas
        FOREIGN KEY (id_cita) REFERENCES citas (id_cita),

    -- Relación N:N (parte 2) -> un tratamiento puede estar en varias citas
    CONSTRAINT fk_ct_tratamientos
        FOREIGN KEY (id_tratamiento) REFERENCES tratamientos (id_tratamiento)
);

-- INSERTS
-- INSERTS
INSERT INTO duenos (id_dueno, nombre, apellido, dni, telefono, email) VALUES
(1, 'María', 'González', '30111222', '3624-111111', 'maria.gonzalez@mail.com'),
(2, 'Carlos', 'Pérez', '28333444', '3624-222222', 'carlos.perez@mail.com'),
(3, 'Lucía', 'Fernández', '35555666', '3624-333333', 'lucia.fernandez@mail.com');

INSERT INTO mascotas (id_mascota, id_dueno, nombre, especie, raza, fecha_nacimiento, peso_kg) VALUES
(1, 1, 'Firulais', 'Perro', 'Labrador', '2019-03-15', 28.50),
(2, 1, 'Michi', 'Gato', 'Siamés', '2021-07-02', 4.20),
(3, 2, 'Rocky', 'Perro', 'Bulldog', '2018-11-20', 24.00),
(4, 3, 'Piolín', 'Ave', 'Canario', '2023-01-10', 0.03);

INSERT INTO historias_clinicas (id_historia, id_mascota, grupo_sanguineo, alergias, observaciones) VALUES
(1, 1, 'DEA 1.1', 'Ninguna conocida', 'Control anual al día'),
(2, 2, NULL, 'Alergia al pollo', 'Dieta hipoalergénica'),
(3, 3, 'DEA 4', NULL, 'Problemas respiratorios leves'),
(4, 4, NULL, NULL, 'Primera consulta');

INSERT INTO citas (id_cita, id_mascota, fecha_hora, motivo, estado) VALUES
(1, 1, '2026-11-10', 'Vacunación anual', 'realizada'),
(2, 2, '2026-11-12', 'Control de alergias', 'realizada'),
(3, 3, '2026-11-25', 'Revisión respiratoria', 'programada'),
(4, 1, '2026-12-01', 'Control post vacunación', 'programada');

INSERT INTO tratamientos (id_tratamiento, nombre, descripcion, costo) VALUES
(1, 'Vacuna antirrábica', 'Dosis anual contra la rabia', 8000.00),
(2, 'Desparasitación', 'Antiparasitario interno y externo', 5000.00),
(3, 'Limpieza dental', 'Profilaxis dental con anestesia', 25000.00),
(4, 'Antihistamínico', 'Tratamiento para cuadros alérgicos', 6500.00);

INSERT INTO cita_tratamiento (id_cita, id_tratamiento, cantidad, observaciones) VALUES
(1, 1, 1, 'Sin reacciones adversas'),
(1, 2, 1, 'Dosis según peso'),
(2, 4, 2, 'Dos dosis, una por semana'),
(3, 2, 1, NULL),
(4, 1, 1, 'Refuerzo');