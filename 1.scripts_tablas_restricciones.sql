-- =====================================================================
--  Tienda TCG Pokémon - Grupo L3-ABS-1
--  1. Creación de tablas y restricciones (MariaDB)
--  Cada restricción declarativa lleva el código que usa la matriz de
--  trazabilidad MC/SQL del README (sección 8).
-- =====================================================================

DROP TABLE IF EXISTS IntercambiosCartas;
DROP TABLE IF EXISTS Intercambios;
DROP TABLE IF EXISTS CartasUsuario;
DROP TABLE IF EXISTS LineasPedido;
DROP TABLE IF EXISTS Pedidos;
DROP TABLE IF EXISTS ProductosTienda;
DROP TABLE IF EXISTS CartasCatalogo;
DROP TABLE IF EXISTS Expansiones;
DROP TABLE IF EXISTS Usuarios;

-- TABLA-1 · Entidad Usuario
CREATE TABLE Usuarios (
  usuarioId       INT AUTO_INCREMENT PRIMARY KEY,
  nombre          VARCHAR(60)   NOT NULL,
  email           VARCHAR(120)  NOT NULL,
  contrasena      VARCHAR(255)  NOT NULL,
  direccionEnvio  VARCHAR(255)  NOT NULL,
  saldoMonedero   DECIMAL(10,2) NOT NULL DEFAULT 0,
  CONSTRAINT uq_usuario_email  UNIQUE (email),                 -- CONST-1
  CONSTRAINT ck_usuario_saldo  CHECK (saldoMonedero >= 0)      -- CONST-2
);

-- TABLA-2 · Entidad Expansion
CREATE TABLE Expansiones (
  expansionId       INT AUTO_INCREMENT PRIMARY KEY,
  nombre            VARCHAR(80)  NOT NULL,
  fechaLanzamiento  DATE         NOT NULL,
  icono             VARCHAR(255) NOT NULL,
  legalEnTorneos    BOOLEAN      NOT NULL DEFAULT FALSE,
  CONSTRAINT uq_expansion_nombre UNIQUE (nombre)               -- CONST-3
);

-- TABLA-3 · Entidad CartaCatalogo (componente de Expansion)
CREATE TABLE CartasCatalogo (
  cartaCatalogoId  INT AUTO_INCREMENT PRIMARY KEY,
  expansionId      INT          NOT NULL,
  nombre           VARCHAR(80)  NOT NULL,
  numeroColeccion  VARCHAR(15)  NOT NULL,
  rareza           ENUM('comun','infrecuente','rara','raraDoble',
                        'ilustracionRara','ilustracionEspecial','hiperRara') NOT NULL,
  tipoEnergia      ENUM('planta','fuego','agua','rayo','psiquica','lucha',
                        'oscura','metalica','dragon','incolora') NULL,
  imagen           VARCHAR(255) NOT NULL,
  CONSTRAINT fk_cartacat_expansion FOREIGN KEY (expansionId)    -- CONST-4
    REFERENCES Expansiones (expansionId) ON DELETE CASCADE,
  CONSTRAINT uq_cartacat_numero UNIQUE (expansionId, numeroColeccion)  -- CONST-5
);

-- TABLA-4 · Jerarquía ProductoTienda {completa, disjunta}:
--           ProductoTienda + Sellado + Accesorio + CartaSuelta en una sola tabla
CREATE TABLE ProductosTienda (
  productoId          INT AUTO_INCREMENT PRIMARY KEY,
  nombre              VARCHAR(120)  NOT NULL,
  precio              DECIMAL(10,2) NOT NULL,
  stock               INT           NOT NULL DEFAULT 0,
  imagen              VARCHAR(255)  NOT NULL,
  tipo                ENUM('sellado','accesorio','cartaSuelta') NOT NULL,
  -- Sellado
  numeroSobres        INT NULL,
  expansionId         INT NULL,
  -- Accesorio
  categoria           VARCHAR(60) NULL,
  -- CartaSuelta
  cartaCatalogoId     INT NULL,
  estadoConservacion  ENUM('mint','nearMint','lightlyPlayed','damaged') NULL,
  idioma              ENUM('espanol','ingles','japones','frances','aleman','italiano') NULL,
  CONSTRAINT ck_producto_precio CHECK (precio >= 0),            -- CONST-6
  CONSTRAINT ck_producto_stock  CHECK (stock >= 0),             -- CONST-7
  CONSTRAINT ck_producto_tipo CHECK (                           -- CONST-8
       (tipo = 'sellado'     AND numeroSobres IS NOT NULL AND numeroSobres > 0
                             AND categoria IS NULL AND cartaCatalogoId IS NULL
                             AND estadoConservacion IS NULL AND idioma IS NULL)
    OR (tipo = 'accesorio'   AND categoria IS NOT NULL
                             AND numeroSobres IS NULL AND expansionId IS NULL
                             AND cartaCatalogoId IS NULL
                             AND estadoConservacion IS NULL AND idioma IS NULL)
    OR (tipo = 'cartaSuelta' AND cartaCatalogoId IS NOT NULL
                             AND estadoConservacion IS NOT NULL AND idioma IS NOT NULL
                             AND numeroSobres IS NULL AND expansionId IS NULL
                             AND categoria IS NULL)
  ),
  CONSTRAINT fk_producto_expansion FOREIGN KEY (expansionId)    -- CONST-9
    REFERENCES Expansiones (expansionId),
  CONSTRAINT fk_producto_cartacat FOREIGN KEY (cartaCatalogoId) -- CONST-10
    REFERENCES CartasCatalogo (cartaCatalogoId)
);

-- TABLA-5 · Entidad Pedido (el total es derivado: función fTotalPedido)
CREATE TABLE Pedidos (
  pedidoId   INT AUTO_INCREMENT PRIMARY KEY,
  usuarioId  INT      NOT NULL,
  numero     INT      NOT NULL,
  fecha      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  estado     ENUM('pagado','enviado','entregado') NOT NULL DEFAULT 'pagado',
  CONSTRAINT fk_pedido_usuario FOREIGN KEY (usuarioId)          -- CONST-11
    REFERENCES Usuarios (usuarioId),
  CONSTRAINT uq_pedido_numero UNIQUE (numero)                   -- CONST-12
);

-- TABLA-6 · Entidad LineaPedido (componente de Pedido; el orden lo da lineaPedidoId)
CREATE TABLE LineasPedido (
  lineaPedidoId   INT AUTO_INCREMENT PRIMARY KEY,
  pedidoId        INT           NOT NULL,
  productoId      INT           NOT NULL,
  cantidad        INT           NOT NULL,
  precioUnitario  DECIMAL(10,2) NOT NULL,
  CONSTRAINT fk_linea_pedido FOREIGN KEY (pedidoId)             -- CONST-13
    REFERENCES Pedidos (pedidoId) ON DELETE CASCADE,
  CONSTRAINT fk_linea_producto FOREIGN KEY (productoId)         -- CONST-14
    REFERENCES ProductosTienda (productoId),
  CONSTRAINT ck_linea_cantidad CHECK (cantidad > 0),            -- CONST-15
  CONSTRAINT ck_linea_precio   CHECK (precioUnitario >= 0),     -- CONST-16
  CONSTRAINT uq_linea_producto UNIQUE (pedidoId, productoId)    -- CONST-17
);

-- TABLA-7 · Entidad CartaUsuario
CREATE TABLE CartasUsuario (
  cartaUsuarioId        INT AUTO_INCREMENT PRIMARY KEY,
  usuarioId             INT     NOT NULL,
  cartaCatalogoId       INT     NOT NULL,
  estadoConservacion    ENUM('mint','nearMint','lightlyPlayed','damaged') NOT NULL,
  idioma                ENUM('espanol','ingles','japones','frances','aleman','italiano') NOT NULL,
  disponibleParaTradeo  BOOLEAN NOT NULL DEFAULT FALSE,
  CONSTRAINT fk_cartausr_usuario FOREIGN KEY (usuarioId)        -- CONST-18
    REFERENCES Usuarios (usuarioId),
  CONSTRAINT fk_cartausr_cartacat FOREIGN KEY (cartaCatalogoId) -- CONST-19
    REFERENCES CartasCatalogo (cartaCatalogoId)
);

-- TABLA-8 · Entidad Intercambio
--   valoracionOfertante = puntuación que el ofertante da al receptor
--   valoracionReceptor  = puntuación que el receptor da al ofertante
CREATE TABLE Intercambios (
  intercambioId        INT AUTO_INCREMENT PRIMARY KEY,
  ofertanteId          INT      NOT NULL,
  receptorId           INT      NOT NULL,
  fechaCreacion        DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  estado               ENUM('pendiente','aceptado','rechazado','enviado',
                            'completado','disputa') NOT NULL DEFAULT 'pendiente',
  trackingOfertante    VARCHAR(40) NULL,
  trackingReceptor     VARCHAR(40) NULL,
  valoracionOfertante  TINYINT NULL,
  valoracionReceptor   TINYINT NULL,
  CONSTRAINT fk_interc_ofertante FOREIGN KEY (ofertanteId)      -- CONST-20
    REFERENCES Usuarios (usuarioId),
  CONSTRAINT fk_interc_receptor FOREIGN KEY (receptorId)        -- CONST-21
    REFERENCES Usuarios (usuarioId),
  CONSTRAINT ck_interc_participantes                            -- CONST-22
    CHECK (ofertanteId <> receptorId),
  CONSTRAINT ck_interc_valoraciones CHECK (                     -- CONST-23
        (valoracionOfertante IS NULL OR valoracionOfertante BETWEEN 1 AND 5)
    AND (valoracionReceptor  IS NULL OR valoracionReceptor  BETWEEN 1 AND 5)
  ),
  CONSTRAINT ck_interc_valoracion_completado CHECK (            -- CONST-24
    estado = 'completado'
    OR (valoracionOfertante IS NULL AND valoracionReceptor IS NULL)
  ),
  CONSTRAINT ck_interc_tracking CHECK (                         -- CONST-25
    estado <> 'completado'
    OR (trackingOfertante IS NOT NULL AND trackingReceptor IS NOT NULL)
  )
);

-- TABLA-9 · Asociación Intercambio incluye CartaUsuario (* a 2..*)
CREATE TABLE IntercambiosCartas (
  intercambioId   INT NOT NULL,
  cartaUsuarioId  INT NOT NULL,
  PRIMARY KEY (intercambioId, cartaUsuarioId),
  CONSTRAINT fk_ic_intercambio FOREIGN KEY (intercambioId)      -- CONST-26
    REFERENCES Intercambios (intercambioId) ON DELETE CASCADE,
  CONSTRAINT fk_ic_carta FOREIGN KEY (cartaUsuarioId)           -- CONST-27
    REFERENCES CartasUsuario (cartaUsuarioId)
);
