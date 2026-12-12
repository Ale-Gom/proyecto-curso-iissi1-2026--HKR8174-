-- =====================================================================
--  Tienda TCG Pokémon - Grupo L3-ABS-1
--  2. Funciones y procedimientos (MariaDB)
--  Funciones que calculan los atributos derivados del modelo conceptual,
--  que no se almacenan en tablas para no introducir redundancia.
-- =====================================================================

DROP FUNCTION IF EXISTS fTotalPedido;
DROP FUNCTION IF EXISTS fReputacionTradeo;

DELIMITER //

-- FUNC-1 · R5 {totalPedido} · atributo derivado Pedido./total
-- total = suma de cantidad x precioUnitario de todas las líneas del pedido.
CREATE FUNCTION fTotalPedido(p_pedidoId INT)
RETURNS DECIMAL(10,2)
READS SQL DATA
BEGIN
  RETURN (SELECT COALESCE(SUM(cantidad * precioUnitario), 0)
            FROM LineasPedido
           WHERE pedidoId = p_pedidoId);
END//

-- FUNC-2 · R4 {valoracionYReputacion} · RN-05 · atributo derivado Usuario./reputacionTradeo
-- Media de las valoraciones que ha recibido el usuario en intercambios completados.
-- Devuelve NULL si no tiene ninguna (un usuario sin valoraciones no tiene 0 estrellas).
CREATE FUNCTION fReputacionTradeo(p_usuarioId INT)
RETURNS DECIMAL(3,2)
READS SQL DATA
BEGIN
  RETURN (SELECT AVG(v.puntuacion)
            FROM (SELECT valoracionOfertante AS puntuacion
                    FROM Intercambios
                   WHERE receptorId = p_usuarioId
                     AND estado = 'completado'
                     AND valoracionOfertante IS NOT NULL
                  UNION ALL
                  SELECT valoracionReceptor
                    FROM Intercambios
                   WHERE ofertanteId = p_usuarioId
                     AND estado = 'completado'
                     AND valoracionReceptor IS NOT NULL) v);
END//

DELIMITER ;
