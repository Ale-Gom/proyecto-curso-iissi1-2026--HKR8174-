-- =====================================================================
--  Tienda TCG Pokémon - Grupo L3-ABS-1
--  3. Cursores y listados de consultas (MariaDB)
--  Un procedimiento por cada requisito funcional (RF-01 a RF-10) del
--  README, más un procedimiento con cursor.
--  Los filtros opcionales se desactivan pasando NULL.
--  Requiere haber ejecutado antes los scripts 1 y 2 (usa fTotalPedido,
--  fReputacionTradeo y fEsParticipante).
-- =====================================================================

DROP PROCEDURE IF EXISTS pListarProductos;
DROP PROCEDURE IF EXISTS pDetalleProducto;
DROP PROCEDURE IF EXISTS pListarExpansiones;
DROP PROCEDURE IF EXISTS pCartasDeExpansion;
DROP PROCEDURE IF EXISTS pCarpetaUsuario;
DROP PROCEDURE IF EXISTS pBuscarEjemplaresTradeo;
DROP PROCEDURE IF EXISTS pHistorialPedidos;
DROP PROCEDURE IF EXISTS pDetallePedido;
DROP PROCEDURE IF EXISTS pListarIntercambios;
DROP PROCEDURE IF EXISTS pDetalleIntercambio;

DELIMITER //

-- RF-01 · Catálogo de productos de la tienda
-- Filtra por tipo ('sellado', 'accesorio' o 'cartaSuelta') y por rango
-- de precio, y ordena por precio. Un producto con stock 0 aparece como
-- agotado (RN-01).
CREATE PROCEDURE pListarProductos(
  IN p_tipo       VARCHAR(20),
  IN p_precioMin  DECIMAL(10,2),
  IN p_precioMax  DECIMAL(10,2)
)
BEGIN
  SELECT productoId,
         nombre,
         tipo,
         precio,
         stock,
         IF(stock = 0, 'Agotado', 'Disponible') AS disponibilidad,
         imagen
    FROM ProductosTienda
   WHERE (p_tipo IS NULL OR tipo = p_tipo)
     AND (p_precioMin IS NULL OR precio >= p_precioMin)
     AND (p_precioMax IS NULL OR precio <= p_precioMax)
   ORDER BY precio;
END//

-- RF-02 · Detalle de un producto
-- Ficha completa. Según el tipo se rellenan las columnas propias:
-- sellado (nº de sobres y expansión), accesorio (categoría) o carta
-- suelta (datos del catálogo, estado e idioma). El resto salen a NULL.
CREATE PROCEDURE pDetalleProducto(IN p_productoId INT)
BEGIN
  SELECT p.productoId,
         p.nombre,
         p.tipo,
         p.precio,
         p.stock,
         p.imagen,
         p.numeroSobres,
         es.nombre          AS expansionSellado,
         p.categoria,
         c.nombre           AS cartaNombre,
         c.numeroColeccion  AS cartaNumero,
         c.rareza           AS cartaRareza,
         ec.nombre          AS cartaExpansion,
         p.estadoConservacion,
         p.idioma
    FROM ProductosTienda p
    LEFT JOIN Expansiones es    ON es.expansionId = p.expansionId
    LEFT JOIN CartasCatalogo c  ON c.cartaCatalogoId = p.cartaCatalogoId
    LEFT JOIN Expansiones ec    ON ec.expansionId = c.expansionId
   WHERE p.productoId = p_productoId;
END//

-- RF-03 · Listado de expansiones
-- Ordenadas por fecha de lanzamiento. Con p_soloLegales = TRUE solo se
-- muestran las legales en torneos; con NULL o FALSE, todas.
CREATE PROCEDURE pListarExpansiones(IN p_soloLegales BOOLEAN)
BEGIN
  SELECT e.expansionId,
         e.nombre,
         e.fechaLanzamiento,
         e.icono,
         e.legalEnTorneos,
         COUNT(c.cartaCatalogoId) AS numeroCartas
    FROM Expansiones e
    LEFT JOIN CartasCatalogo c ON c.expansionId = e.expansionId
   WHERE p_soloLegales IS NULL
      OR p_soloLegales = FALSE
      OR e.legalEnTorneos = TRUE
   GROUP BY e.expansionId, e.nombre, e.fechaLanzamiento, e.icono, e.legalEnTorneos
   ORDER BY e.fechaLanzamiento;
END//

-- RF-04 · Cartas del catálogo por expansión
-- Ordenadas por número de colección, con filtros opcionales por rareza
-- y por tipo de energía. Dentro de una expansión todos los números
-- tienen el mismo denominador (p. ej. '/165'), así que ordenar primero
-- por longitud y después por texto equivale a ordenar por número
-- (2/165 antes que 10/165).
CREATE PROCEDURE pCartasDeExpansion(
  IN p_expansionId  INT,
  IN p_rareza       VARCHAR(30),
  IN p_tipoEnergia  VARCHAR(20)
)
BEGIN
  SELECT cartaCatalogoId,
         numeroColeccion,
         nombre,
         rareza,
         tipoEnergia,
         imagen
    FROM CartasCatalogo
   WHERE expansionId = p_expansionId
     AND (p_rareza IS NULL OR rareza = p_rareza)
     AND (p_tipoEnergia IS NULL OR tipoEnergia = p_tipoEnergia)
   ORDER BY LENGTH(numeroColeccion), numeroColeccion;
END//

-- RF-05 · Carpeta de un usuario (inventario)
-- Todas sus cartas con estado de conservación, idioma y disponibilidad
-- de tradeo. Con p_soloDisponibles = TRUE solo las que ofrece para
-- intercambio.
CREATE PROCEDURE pCarpetaUsuario(
  IN p_usuarioId        INT,
  IN p_soloDisponibles  BOOLEAN
)
BEGIN
  SELECT cu.cartaUsuarioId,
         c.nombre AS carta,
         c.numeroColeccion,
         e.nombre AS expansion,
         c.rareza,
         cu.estadoConservacion,
         cu.idioma,
         cu.disponibleParaTradeo
    FROM CartasUsuario cu
    JOIN CartasCatalogo c ON c.cartaCatalogoId = cu.cartaCatalogoId
    JOIN Expansiones e    ON e.expansionId = c.expansionId
   WHERE cu.usuarioId = p_usuarioId
     AND (p_soloDisponibles IS NULL
          OR p_soloDisponibles = FALSE
          OR cu.disponibleParaTradeo = TRUE)
   ORDER BY e.fechaLanzamiento, LENGTH(c.numeroColeccion), c.numeroColeccion;
END//

-- RF-06 · Búsqueda de ejemplares para tradeo
-- Ejemplares físicos de una carta del catálogo que otros usuarios
-- tienen disponibles para tradeo (las cartas comprometidas en un
-- intercambio activo ya figuran como no disponibles - RN-03).
-- Ordenados por mejor reputación; los usuarios sin valoraciones
-- (reputación NULL, RN-05) salen al final. p_solicitanteId excluye las
-- cartas del propio solicitante (puede ser NULL).
CREATE PROCEDURE pBuscarEjemplaresTradeo(
  IN p_cartaCatalogoId  INT,
  IN p_solicitanteId    INT
)
BEGIN
  SELECT cu.cartaUsuarioId,
         u.usuarioId                     AS duenoId,
         u.nombre                        AS dueno,
         fReputacionTradeo(u.usuarioId)  AS reputacionTradeo,
         cu.estadoConservacion,
         cu.idioma
    FROM CartasUsuario cu
    JOIN Usuarios u ON u.usuarioId = cu.usuarioId
   WHERE cu.cartaCatalogoId = p_cartaCatalogoId
     AND cu.disponibleParaTradeo = TRUE
     AND (p_solicitanteId IS NULL OR cu.usuarioId <> p_solicitanteId)
   ORDER BY reputacionTradeo DESC;
END//

-- RF-07 · Historial de pedidos de un usuario
-- Ordenados por fecha (el más reciente primero), con el total calculado
-- por fTotalPedido y el estado actual.
CREATE PROCEDURE pHistorialPedidos(IN p_usuarioId INT)
BEGIN
  SELECT pedidoId,
         numero,
         fecha,
         fTotalPedido(pedidoId) AS total,
         estado
    FROM Pedidos
   WHERE usuarioId = p_usuarioId
   ORDER BY fecha DESC;
END//

-- RF-08 · Detalle de un pedido
-- Devuelve dos resultados: (1) la cabecera con el total y (2) las
-- líneas con producto, cantidad, precio unitario (el de la compra, no
-- el actual) y subtotal. El pedido debe pertenecer al usuario.
CREATE PROCEDURE pDetallePedido(
  IN p_pedidoId   INT,
  IN p_usuarioId  INT
)
BEGIN
  IF NOT EXISTS (SELECT * FROM Pedidos
                  WHERE pedidoId = p_pedidoId
                    AND usuarioId = p_usuarioId) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RF-08: el pedido no existe o no pertenece al usuario';
  END IF;

  SELECT p.pedidoId,
         p.numero,
         p.fecha,
         p.estado,
         u.nombre                 AS cliente,
         u.direccionEnvio,
         fTotalPedido(p.pedidoId) AS total
    FROM Pedidos p
    JOIN Usuarios u ON u.usuarioId = p.usuarioId
   WHERE p.pedidoId = p_pedidoId;

  SELECT pr.productoId,
         pr.nombre                      AS producto,
         pr.tipo,
         l.cantidad,
         l.precioUnitario,
         l.cantidad * l.precioUnitario  AS subtotal
    FROM LineasPedido l
    JOIN ProductosTienda pr ON pr.productoId = l.productoId
   WHERE l.pedidoId = p_pedidoId
   ORDER BY l.lineaPedidoId;
END//

-- RF-09 · Listado de intercambios de un usuario
-- Separa los propuestos (es ofertante) de los recibidos (es receptor).
-- p_rol: 'propuestos', 'recibidos' o NULL (ambos).
-- p_estado: filtro opcional por estado del intercambio.
CREATE PROCEDURE pListarIntercambios(
  IN p_usuarioId  INT,
  IN p_rol        VARCHAR(10),
  IN p_estado     VARCHAR(15)
)
BEGIN
  SELECT i.intercambioId,
         'propuesto' AS rol,
         u.nombre    AS otroParticipante,
         i.estado,
         i.fechaCreacion,
         (SELECT COUNT(*)
            FROM IntercambiosCartas ic
           WHERE ic.intercambioId = i.intercambioId) AS numeroCartas
    FROM Intercambios i
    JOIN Usuarios u ON u.usuarioId = i.receptorId
   WHERE i.ofertanteId = p_usuarioId
     AND (p_rol IS NULL OR p_rol = 'propuestos')
     AND (p_estado IS NULL OR i.estado = p_estado)
  UNION
  SELECT i.intercambioId,
         'recibido',
         u.nombre,
         i.estado,
         i.fechaCreacion,
         (SELECT COUNT(*)
            FROM IntercambiosCartas ic
           WHERE ic.intercambioId = i.intercambioId)
    FROM Intercambios i
    JOIN Usuarios u ON u.usuarioId = i.ofertanteId
   WHERE i.receptorId = p_usuarioId
     AND (p_rol IS NULL OR p_rol = 'recibidos')
     AND (p_estado IS NULL OR i.estado = p_estado)
  ORDER BY rol DESC, fechaCreacion DESC;
END//

-- RF-10 · Detalle de un intercambio
-- Devuelve dos resultados: (1) la cabecera con participantes, estado,
-- fecha, códigos de seguimiento y valoraciones; (2) las cartas
-- aportadas por cada parte. El usuario debe ser uno de los dos
-- participantes.
-- Al completarse un intercambio el trigger tResolverIntercambio cambia
-- el dueño de las cartas, así que en un intercambio completado la carta
-- que aportó el ofertante es la que ahora tiene el receptor, y al revés.
CREATE PROCEDURE pDetalleIntercambio(
  IN p_intercambioId  INT,
  IN p_usuarioId      INT
)
BEGIN
  IF NOT fEsParticipante(p_intercambioId, p_usuarioId) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RF-10: el intercambio no existe o el usuario no participa en el';
  END IF;

  SELECT i.intercambioId,
         i.estado,
         i.fechaCreacion,
         uo.nombre                        AS ofertante,
         ur.nombre                        AS receptor,
         i.trackingOfertante,
         i.trackingReceptor,
         i.valoracionOfertante            AS valoracionOfertanteAlReceptor,
         i.valoracionReceptor             AS valoracionReceptorAlOfertante
    FROM Intercambios i
    JOIN Usuarios uo ON uo.usuarioId = i.ofertanteId
    JOIN Usuarios ur ON ur.usuarioId = i.receptorId
   WHERE i.intercambioId = p_intercambioId;

  SELECT 'ofertante' AS aportadaPor,
         uo.nombre   AS participante,
         cu.cartaUsuarioId,
         c.nombre    AS carta,
         c.numeroColeccion,
         cu.estadoConservacion,
         cu.idioma
    FROM Intercambios i
    JOIN Usuarios uo           ON uo.usuarioId = i.ofertanteId
    JOIN IntercambiosCartas ic ON ic.intercambioId = i.intercambioId
    JOIN CartasUsuario cu      ON cu.cartaUsuarioId = ic.cartaUsuarioId
    JOIN CartasCatalogo c      ON c.cartaCatalogoId = cu.cartaCatalogoId
   WHERE i.intercambioId = p_intercambioId
     AND ((i.estado <> 'completado' AND cu.usuarioId = i.ofertanteId)
       OR (i.estado = 'completado'  AND cu.usuarioId = i.receptorId))
  UNION
  SELECT 'receptor',
         ur.nombre,
         cu.cartaUsuarioId,
         c.nombre,
         c.numeroColeccion,
         cu.estadoConservacion,
         cu.idioma
    FROM Intercambios i
    JOIN Usuarios ur           ON ur.usuarioId = i.receptorId
    JOIN IntercambiosCartas ic ON ic.intercambioId = i.intercambioId
    JOIN CartasUsuario cu      ON cu.cartaUsuarioId = ic.cartaUsuarioId
    JOIN CartasCatalogo c      ON c.cartaCatalogoId = cu.cartaCatalogoId
   WHERE i.intercambioId = p_intercambioId
     AND ((i.estado <> 'completado' AND cu.usuarioId = i.receptorId)
       OR (i.estado = 'completado'  AND cu.usuarioId = i.ofertanteId))
  ORDER BY aportadaPor, cartaUsuarioId;
END//

-- =====================================================================
--  Ejemplos de uso (ejecutar tras cargar el script 5)
-- =====================================================================
-- CALL pListarProductos(NULL, NULL, NULL);               -- RF-01 todo, más barato primero
-- CALL pListarProductos('sellado', 10, 100);             -- RF-01 sellado entre 10 y 100 EUR
-- CALL pDetalleProducto(10);                             -- RF-02 carta suelta
-- CALL pListarExpansiones(TRUE);                         -- RF-03 solo legales en torneos
-- CALL pCartasDeExpansion(4, NULL, NULL);                -- RF-04 expansión 151
-- CALL pCartasDeExpansion(4, 'raraDoble', 'psiquica');   -- RF-04 con filtros
-- CALL pCarpetaUsuario(1, FALSE);                        -- RF-05 carpeta completa de Ash
-- CALL pCarpetaUsuario(1, TRUE);                         -- RF-05 solo lo ofrecido a tradeo
-- CALL pBuscarEjemplaresTradeo(11, NULL);                -- RF-06 quién ofrece Charizard ex
-- CALL pHistorialPedidos(1);                             -- RF-07
-- CALL pDetallePedido(1, 1);                             -- RF-08
-- CALL pListarIntercambios(1, NULL, NULL);               -- RF-09 todos los de Ash
-- CALL pListarIntercambios(1, 'propuestos', 'completado');-- RF-09 con filtros
-- CALL pDetalleIntercambio(4, 1);                        -- RF-10 intercambio completado
