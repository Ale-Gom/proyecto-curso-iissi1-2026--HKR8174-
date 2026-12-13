-- =====================================================================
--  Tienda TCG Pokémon - Grupo L3-ABS-1
--  5. Datos de prueba (MariaDB)
--  Ejecutar después de los scripts 1, 2 y 4: los triggers están
--  activos, así que los datos se cargan siguiendo las reglas de negocio:
--   · las líneas de pedido descuentan el stock (TRIG-1), por eso el
--     stock de los productos es el INICIAL, anterior a los pedidos;
--   · las cartas se añaden a un intercambio estando disponibles y
--     quedan bloqueadas (TRIG-2, 3, 4);
--   · los estados de un intercambio avanzan con UPDATE siguiendo las
--     transiciones válidas (TRIG-5) y, al completarse o rechazarse,
--     las cartas cambian de dueño o se liberan (TRIG-6).
--  El script se puede ejecutar varias veces: vacía las tablas antes.
-- =====================================================================

SET FOREIGN_KEY_CHECKS = 0;
TRUNCATE TABLE IntercambiosCartas;
TRUNCATE TABLE Intercambios;
TRUNCATE TABLE CartasUsuario;
TRUNCATE TABLE LineasPedido;
TRUNCATE TABLE Pedidos;
TRUNCATE TABLE ProductosTienda;
TRUNCATE TABLE CartasCatalogo;
TRUNCATE TABLE Expansiones;
TRUNCATE TABLE Usuarios;
SET FOREIGN_KEY_CHECKS = 1;

-- ---------------------------------------------------------------------
-- Usuarios (RI-01). El 7 no tiene intercambios: sin reputación (RN-05).
-- ---------------------------------------------------------------------
INSERT INTO Usuarios (usuarioId, nombre, email, contrasena, direccionEnvio, saldoMonedero) VALUES
(1, 'Ash Ketchum',      'ash.ketchum@example.com',      'hash_demo_ash',     'Calle Sierpes 12, 41004 Sevilla',          50.00),
(2, 'Misty Waterflower','misty.waterflower@example.com','hash_demo_misty',   'Avenida de la Constitución 5, 41004 Sevilla', 120.50),
(3, 'Brock Harrison',   'brock.harrison@example.com',   'hash_demo_brock',   'Calle Betis 33, 41010 Sevilla',             0.00),
(4, 'Gary Oak',         'gary.oak@example.com',         'hash_demo_gary',    'Calle Feria 80, 41003 Sevilla',            75.25),
(5, 'Dawn Berlitz',     'dawn.berlitz@example.com',     'hash_demo_dawn',    'Gran Vía 21, 18001 Granada',               10.00),
(6, 'Serena Yvonne',    'serena.yvonne@example.com',    'hash_demo_serena',  'Calle Larios 9, 29005 Málaga',            200.00),
(7, 'Cynthia Shirona',  'cynthia.shirona@example.com',  'hash_demo_cynthia', 'Paseo de Gracia 101, 08008 Barcelona',     35.80);

-- ---------------------------------------------------------------------
-- Expansiones (RI-04)
-- ---------------------------------------------------------------------
INSERT INTO Expansiones (expansionId, nombre, fechaLanzamiento, icono, legalEnTorneos) VALUES
(1, 'Base Set',              '1999-01-09', 'iconos/base-set.png',       FALSE),
(2, 'Espada y Escudo',       '2020-02-07', 'iconos/espada-escudo.png',  FALSE),
(3, 'Evoluciones en Paldea', '2023-06-09', 'iconos/evoluciones-paldea.png', FALSE),
(4, '151',                   '2023-09-22', 'iconos/151.png',            TRUE),
(5, 'Corona Estelar',        '2024-09-13', 'iconos/corona-estelar.png', TRUE),
(6, 'Chispas Fulgurantes',   '2024-11-08', 'iconos/chispas-fulgurantes.png', TRUE);

-- ---------------------------------------------------------------------
-- Catálogo de cartas (RI-05). Hay cartas sin tipo de energía (Entrenador).
-- ---------------------------------------------------------------------
INSERT INTO CartasCatalogo (cartaCatalogoId, expansionId, nombre, numeroColeccion, rareza, tipoEnergia, imagen) VALUES
-- Base Set
(1,  1, 'Charizard',        '4/102',    'rara',                'fuego',    'cartas/base-004.png'),
(2,  1, 'Blastoise',        '2/102',    'rara',                'agua',     'cartas/base-002.png'),
(3,  1, 'Pikachu',          '58/102',   'comun',               'rayo',     'cartas/base-058.png'),
(4,  1, 'Alakazam',         '1/102',    'rara',                'psiquica', 'cartas/base-001.png'),
-- Espada y Escudo
(5,  2, 'Zacian V',         '138/202',  'raraDoble',           'metalica', 'cartas/espada-138.png'),
(6,  2, 'Cinderace',        '34/202',   'infrecuente',         'fuego',    'cartas/espada-034.png'),
-- Evoluciones en Paldea
(7,  3, 'Gardevoir ex',     '86/193',   'raraDoble',           'psiquica', 'cartas/paldea-086.png'),
(8,  3, 'Magikarp',         '63/193',   'comun',               'agua',     'cartas/paldea-063.png'),
(9,  3, 'Chien-Pao ex',     '61/193',   'raraDoble',           'agua',     'cartas/paldea-061.png'),
(10, 3, 'Iono',             '185/193',  'ilustracionRara',     NULL,       'cartas/paldea-185.png'),
-- 151
(11, 4, 'Charizard ex',     '199/165',  'ilustracionEspecial', 'fuego',    'cartas/151-199.png'),
(12, 4, 'Mew ex',           '151/165',  'raraDoble',           'psiquica', 'cartas/151-151.png'),
(13, 4, 'Bulbasaur',        '1/165',    'comun',               'planta',   'cartas/151-001.png'),
(14, 4, 'Pikachu',          '25/165',   'comun',               'rayo',     'cartas/151-025.png'),
(15, 4, 'Mewtwo ex',        '150/165',  'hiperRara',           'psiquica', 'cartas/151-150.png'),
(16, 4, 'Invitación de Erika','196/165','ilustracionEspecial', NULL,       'cartas/151-196.png'),
-- Corona Estelar
(17, 5, 'Terapagos ex',     '128/142',  'raraDoble',           'incolora', 'cartas/corona-128.png'),
(18, 5, 'Eevee',            '100/142',  'comun',               'incolora', 'cartas/corona-100.png'),
(19, 5, 'Hydreigon ex',     '98/142',   'raraDoble',           'dragon',   'cartas/corona-098.png'),
-- Chispas Fulgurantes
(20, 6, 'Pikachu ex',       '57/191',   'raraDoble',           'rayo',     'cartas/chispas-057.png'),
(21, 6, 'Milotic ex',       '51/191',   'raraDoble',           'agua',     'cartas/chispas-051.png'),
(22, 6, 'Latias ex',        '76/191',   'raraDoble',           'psiquica', 'cartas/chispas-076.png'),
(23, 6, 'Umbreon ex',       '161/191',  'ilustracionEspecial', 'oscura',   'cartas/chispas-161.png');

-- ---------------------------------------------------------------------
-- Productos de la tienda (RI-02). Stock INICIAL (antes de los pedidos).
--  5: stock 0 desde el principio (agotado, RN-01).
-- 12: stock 1; el pedido 5 lo compra y queda agotado.
-- 6: su precio actual (10.50) es mayor que el de la compra del pedido 1.
-- ---------------------------------------------------------------------
INSERT INTO ProductosTienda
  (productoId, nombre, precio, stock, imagen, tipo, numeroSobres, expansionId, categoria,
   cartaCatalogoId, estadoConservacion, idioma) VALUES
-- Sellado
(1,  'Caja de Sobres Evoluciones en Paldea', 149.90, 20,  'productos/caja-paldea.png',   'sellado', 36,  3, NULL, NULL, NULL, NULL),
(2,  'Caja de Entrenador Élite Corona Estelar', 59.95, 15, 'productos/etb-corona.png',    'sellado', 9,   5, NULL, NULL, NULL, NULL),
(3,  'Sobre Chispas Fulgurantes',              4.95, 100, 'productos/sobre-chispas.png', 'sellado', 1,   6, NULL, NULL, NULL, NULL),
(4,  'Display 151',                          169.00,  5,  'productos/display-151.png',   'sellado', 36,  4, NULL, NULL, NULL, NULL),
(5,  'Blíster Base Set Edición Retro',        19.90,  0,  'productos/blister-base.png',  'sellado', 3,   1, NULL, NULL, NULL, NULL),
-- Accesorios
(6,  'Fundas Pikachu (65 uds.)',              10.50, 60,  'productos/fundas-pikachu.png','accesorio', NULL, NULL, 'Fundas',    NULL, NULL, NULL),
(7,  'Álbum coleccionista 9 bolsillos',       24.90, 25,  'productos/album-9.png',       'accesorio', NULL, NULL, 'Álbumes',   NULL, NULL, NULL),
(8,  'Deck Box Charizard',                    12.50, 30,  'productos/deckbox-charizard.png','accesorio', NULL, NULL, 'Deck box', NULL, NULL, NULL),
(9,  'Tapete de juego Mew',                   29.90, 10,  'productos/tapete-mew.png',    'accesorio', NULL, NULL, 'Tapetes',   NULL, NULL, NULL),
-- Cartas sueltas
(10, 'Charizard ex 199/165 (151)',            89.00,  2,  'productos/carta-151-199.png', 'cartaSuelta', NULL, NULL, NULL, 11, 'nearMint',      'espanol'),
(11, 'Pikachu ex 57/191 (Chispas Fulgurantes)', 7.50, 6,  'productos/carta-chispas-057.png','cartaSuelta', NULL, NULL, NULL, 20, 'mint',          'ingles'),
(12, 'Charizard 4/102 (Base Set)',           350.00,  1,  'productos/carta-base-004.png','cartaSuelta', NULL, NULL, NULL, 1,  'lightlyPlayed', 'ingles'),
(13, 'Gardevoir ex 86/193 (Evoluciones en Paldea)', 3.90, 12, 'productos/carta-paldea-086.png','cartaSuelta', NULL, NULL, NULL, 7, 'nearMint', 'espanol'),
(14, 'Mew ex 151/165 (151)',                 12.00,  3,  'productos/carta-151-151.png', 'cartaSuelta', NULL, NULL, NULL, 12, 'mint',          'japones');

-- ---------------------------------------------------------------------
-- Pedidos y líneas (RI-03). Cada línea descuenta stock (TRIG-1).
-- ---------------------------------------------------------------------
INSERT INTO Pedidos (pedidoId, usuarioId, numero, fecha, estado) VALUES
(1, 1, 100001, '2026-09-12 10:15:00', 'entregado'),
(2, 1, 100002, '2026-10-20 18:40:00', 'enviado'),
(3, 2, 100003, '2026-10-25 12:05:00', 'entregado'),
(4, 3, 100004, '2026-11-02 09:30:00', 'pagado'),
(5, 4, 100005, '2026-11-10 20:10:00', 'entregado'),
(6, 5, 100006, '2026-11-18 16:55:00', 'enviado'),
(7, 6, 100007, '2026-12-01 11:20:00', 'pagado'),
(8, 2, 100008, '2026-12-05 19:45:00', 'pagado');

INSERT INTO LineasPedido (pedidoId, productoId, cantidad, precioUnitario) VALUES
-- Pedido 1: caja + 2 fundas (al precio de entonces, 9.95)            total 169.80
(1, 1, 1, 149.90),
(1, 6, 2,   9.95),
-- Pedido 2: carta suelta                                             total  89.00
(2, 10, 1, 89.00),
-- Pedido 3: ETB + 4 sobres + deck box                                total  92.25
(3, 2, 1, 59.95),
(3, 3, 4,  4.95),
(3, 8, 1, 12.50),
-- Pedido 4: display                                                  total 169.00
(4, 4, 1, 169.00),
-- Pedido 5: Charizard Base Set (último ejemplar) + álbum             total 374.90
(5, 12, 1, 350.00),
(5, 7,  1,  24.90),
-- Pedido 6: 6 sobres + 2 Pikachu ex                                  total  44.70
(6, 3,  6,  4.95),
(6, 11, 2,  7.50),
-- Pedido 7: tapete + 3 Gardevoir + Mew ex                            total  53.60
(7, 9,  1, 29.90),
(7, 13, 3,  3.90),
(7, 14, 1, 12.00),
-- Pedido 8: una funda al precio actual                               total  10.50
(8, 6, 1, 10.50);

-- ---------------------------------------------------------------------
-- Cartas de los usuarios (RI-06). Los dueños son los de ANTES de los
-- intercambios completados más abajo.
-- ---------------------------------------------------------------------
INSERT INTO CartasUsuario (cartaUsuarioId, usuarioId, cartaCatalogoId, estadoConservacion, idioma, disponibleParaTradeo) VALUES
-- Ash (1)
(1,  1, 11, 'mint',           'espanol', TRUE),
(2,  1, 14, 'nearMint',       'espanol', TRUE),
(3,  1, 1,  'lightlyPlayed',  'ingles',  FALSE),   -- no está en venta de tradeo
(4,  1, 20, 'mint',           'ingles',  TRUE),
(5,  1, 13, 'nearMint',       'espanol', TRUE),
-- Misty (2)
(6,  2, 2,  'nearMint',       'ingles',  TRUE),
(7,  2, 9,  'mint',           'espanol', TRUE),
(8,  2, 8,  'nearMint',       'espanol', TRUE),
(9,  2, 12, 'mint',           'japones', TRUE),
(10, 2, 11, 'nearMint',       'ingles',  TRUE),
-- Brock (3)
(11, 3, 5,  'mint',           'ingles',  TRUE),
(12, 3, 7,  'nearMint',       'espanol', TRUE),
(13, 3, 14, 'lightlyPlayed',  'frances', TRUE),
(14, 3, 3,  'damaged',        'ingles',  TRUE),
(15, 3, 17, 'mint',           'espanol', FALSE),
-- Gary (4)
(16, 4, 11, 'mint',           'japones', TRUE),
(17, 4, 4,  'nearMint',       'ingles',  TRUE),
(18, 4, 12, 'nearMint',       'espanol', TRUE),
(19, 4, 20, 'lightlyPlayed',  'aleman',  TRUE),
(20, 4, 7,  'mint',           'ingles',  TRUE),
-- Dawn (5)
(21, 5, 18, 'nearMint',       'espanol', TRUE),
(22, 5, 14, 'mint',           'italiano',TRUE),
(23, 5, 9,  'nearMint',       'ingles',  TRUE),
(24, 5, 13, 'mint',           'espanol', TRUE),
(25, 5, 20, 'mint',           'espanol', TRUE),
-- Serena (6)
(26, 6, 11, 'lightlyPlayed',  'espanol', TRUE),
(27, 6, 17, 'nearMint',       'ingles',  TRUE),
(28, 6, 8,  'damaged',        'espanol', FALSE),
(29, 6, 2,  'lightlyPlayed',  'frances', TRUE),
(30, 6, 22, 'mint',           'japones', TRUE),
-- Cynthia (7): sin intercambios
(31, 7, 16, 'mint',           'espanol', FALSE),
(32, 7, 15, 'nearMint',       'ingles',  FALSE);

-- ---------------------------------------------------------------------
-- Intercambios (RI-07). Todos nacen 'pendiente' y avanzan con UPDATE.
-- ---------------------------------------------------------------------

-- Intercambio 1 · PENDIENTE · Ash propone a Misty (1 carta cada uno)
INSERT INTO Intercambios (intercambioId, ofertanteId, receptorId, fechaCreacion)
VALUES (1, 1, 2, '2026-11-20 10:00:00');
INSERT INTO IntercambiosCartas (intercambioId, cartaUsuarioId) VALUES (1, 2), (1, 8);

-- Intercambio 2 · ACEPTADO · Brock propone a Gary
INSERT INTO Intercambios (intercambioId, ofertanteId, receptorId, fechaCreacion)
VALUES (2, 3, 4, '2026-11-22 17:30:00');
INSERT INTO IntercambiosCartas (intercambioId, cartaUsuarioId) VALUES (2, 12), (2, 17);
UPDATE Intercambios SET estado = 'aceptado' WHERE intercambioId = 2;

-- Intercambio 3 · ENVIADO · Dawn propone a Serena, ambos con código de envío
INSERT INTO Intercambios (intercambioId, ofertanteId, receptorId, fechaCreacion)
VALUES (3, 5, 6, '2026-11-25 09:15:00');
INSERT INTO IntercambiosCartas (intercambioId, cartaUsuarioId) VALUES (3, 25), (3, 30);
UPDATE Intercambios SET estado = 'aceptado' WHERE intercambioId = 3;
UPDATE Intercambios SET estado = 'enviado',
                        trackingOfertante = 'CO-ES-0012345678',
                        trackingReceptor  = 'CO-ES-0087654321'
 WHERE intercambioId = 3;

-- Intercambio 4 · COMPLETADO · Ash y Brock (Bulbasaur por Zacian V)
--   Ash valora a Brock con 5 y Brock valora a Ash con 4.
INSERT INTO Intercambios (intercambioId, ofertanteId, receptorId, fechaCreacion)
VALUES (4, 1, 3, '2026-10-01 12:00:00');
INSERT INTO IntercambiosCartas (intercambioId, cartaUsuarioId) VALUES (4, 5), (4, 11);
UPDATE Intercambios SET estado = 'aceptado' WHERE intercambioId = 4;
UPDATE Intercambios SET estado = 'enviado',
                        trackingOfertante = 'CO-ES-0011112222',
                        trackingReceptor  = 'CO-ES-0033334444'
 WHERE intercambioId = 4;
UPDATE Intercambios SET estado = 'completado',
                        valoracionOfertante = 5,
                        valoracionReceptor  = 4
 WHERE intercambioId = 4;

-- Intercambio 5 · RECHAZADO · Misty propone a Gary; las cartas se liberan
INSERT INTO Intercambios (intercambioId, ofertanteId, receptorId, fechaCreacion)
VALUES (5, 2, 4, '2026-11-05 15:20:00');
INSERT INTO IntercambiosCartas (intercambioId, cartaUsuarioId) VALUES (5, 10), (5, 18);
UPDATE Intercambios SET estado = 'rechazado' WHERE intercambioId = 5;

-- Intercambio 6 · DISPUTA · Serena propone a Ash; solo Serena envió
INSERT INTO Intercambios (intercambioId, ofertanteId, receptorId, fechaCreacion)
VALUES (6, 6, 1, '2026-11-12 19:00:00');
INSERT INTO IntercambiosCartas (intercambioId, cartaUsuarioId) VALUES (6, 26), (6, 1);
UPDATE Intercambios SET estado = 'aceptado' WHERE intercambioId = 6;
UPDATE Intercambios SET estado = 'enviado', trackingOfertante = 'CO-ES-0055556666'
 WHERE intercambioId = 6;
UPDATE Intercambios SET estado = 'disputa' WHERE intercambioId = 6;

-- Intercambio 7 · COMPLETADO · Misty y Dawn (1 carta por 2 cartas)
--   Misty valora a Dawn con 5 y Dawn valora a Misty con 3.
INSERT INTO Intercambios (intercambioId, ofertanteId, receptorId, fechaCreacion)
VALUES (7, 2, 5, '2026-10-10 11:45:00');
INSERT INTO IntercambiosCartas (intercambioId, cartaUsuarioId) VALUES (7, 7), (7, 22), (7, 24);
UPDATE Intercambios SET estado = 'aceptado' WHERE intercambioId = 7;
UPDATE Intercambios SET estado = 'enviado',
                        trackingOfertante = 'CO-ES-0077778888',
                        trackingReceptor  = 'CO-ES-0099990000'
 WHERE intercambioId = 7;
UPDATE Intercambios SET estado = 'completado',
                        valoracionOfertante = 5,
                        valoracionReceptor  = 3
 WHERE intercambioId = 7;

-- Intercambio 8 · COMPLETADO · Gary y Ash; solo Gary valora (a Ash con 4)
INSERT INTO Intercambios (intercambioId, ofertanteId, receptorId, fechaCreacion)
VALUES (8, 4, 1, '2026-10-18 14:10:00');
INSERT INTO IntercambiosCartas (intercambioId, cartaUsuarioId) VALUES (8, 19), (8, 4);
UPDATE Intercambios SET estado = 'aceptado' WHERE intercambioId = 8;
UPDATE Intercambios SET estado = 'enviado',
                        trackingOfertante = 'CO-ES-0021212121',
                        trackingReceptor  = 'CO-ES-0032323232'
 WHERE intercambioId = 8;
UPDATE Intercambios SET estado = 'completado', valoracionOfertante = 4
 WHERE intercambioId = 8;

-- ---------------------------------------------------------------------
-- Tras completarse, las cartas recibidas quedan no disponibles (RN-04).
-- Algunos dueños vuelven a ofrecer alguna carta recibida.
--   11 = Zacian V (ahora de Ash)   · 7 = Chien-Pao ex (ahora de Dawn)
-- ---------------------------------------------------------------------
UPDATE CartasUsuario SET disponibleParaTradeo = TRUE WHERE cartaUsuarioId IN (11, 7);
