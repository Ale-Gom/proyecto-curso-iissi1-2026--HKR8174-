-- =====================================================================
--  Tienda TCG Pokémon - Grupo L3-ABS-1
--  4. Triggers (MariaDB)
--  Implementan las reglas de negocio que no pueden expresarse con
--  restricciones declarativas. Cada trigger lleva el código que usa la
--  matriz de trazabilidad MC/SQL del README (sección 8).
-- =====================================================================

DROP TRIGGER IF EXISTS tStockLineaPedido;
DROP TRIGGER IF EXISTS tCartaDeParticipante;
DROP TRIGGER IF EXISTS tCartaDisponible;
DROP TRIGGER IF EXISTS tBloquearCarta;
DROP TRIGGER IF EXISTS tValidarCambioIntercambio;
DROP TRIGGER IF EXISTS tResolverIntercambio;

DELIMITER //

-- TRIG-1 · R1 {stockSuficiente} · RN-01
-- La cantidad de una línea no puede superar el stock del producto.
-- Al registrar la línea (el pedido se crea ya pagado), el stock se descuenta.
CREATE TRIGGER tStockLineaPedido
BEFORE INSERT ON LineasPedido
FOR EACH ROW
BEGIN
  DECLARE vStock INT;

  SELECT stock INTO vStock
    FROM ProductosTienda
   WHERE productoId = NEW.productoId
     FOR UPDATE;

  IF NEW.cantidad > vStock THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RN-01: no hay stock suficiente del producto';
  END IF;

  UPDATE ProductosTienda
     SET stock = stock - NEW.cantidad
   WHERE productoId = NEW.productoId;
END//

-- TRIG-2 · R2 {participantesYCartasValidos} · RN-02
-- Toda carta incluida en un intercambio pertenece al ofertante o al receptor.
CREATE TRIGGER tCartaDeParticipante
BEFORE INSERT ON IntercambiosCartas
FOR EACH ROW
BEGIN
  DECLARE vDueno INT;
  DECLARE vOfertante INT;
  DECLARE vReceptor INT;

  SELECT usuarioId INTO vDueno
    FROM CartasUsuario
   WHERE cartaUsuarioId = NEW.cartaUsuarioId;

  SELECT ofertanteId, receptorId INTO vOfertante, vReceptor
    FROM Intercambios
   WHERE intercambioId = NEW.intercambioId;

  IF vDueno <> vOfertante AND vDueno <> vReceptor THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RN-02: la carta no pertenece a ningun participante del intercambio';
  END IF;
END//

-- TRIG-3 · R3 {cartaBloqueada} · RN-03
-- Solo se añaden cartas disponibles para tradeo y que no estén ya en
-- otro intercambio activo (pendiente, aceptado o enviado).
CREATE TRIGGER tCartaDisponible
BEFORE INSERT ON IntercambiosCartas
FOR EACH ROW
BEGIN
  DECLARE vDisponible BOOLEAN;
  DECLARE vActivos INT;

  SELECT disponibleParaTradeo INTO vDisponible
    FROM CartasUsuario
   WHERE cartaUsuarioId = NEW.cartaUsuarioId;

  SELECT COUNT(*) INTO vActivos
    FROM IntercambiosCartas ic
    JOIN Intercambios i ON i.intercambioId = ic.intercambioId
   WHERE ic.cartaUsuarioId = NEW.cartaUsuarioId
     AND i.estado IN ('pendiente', 'aceptado', 'enviado');

  IF NOT vDisponible OR vActivos > 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RN-03: la carta no esta disponible para tradeo';
  END IF;
END//

-- TRIG-4 · R3 {cartaBloqueada} · RN-03
-- Al entrar en un intercambio, la carta queda bloqueada.
CREATE TRIGGER tBloquearCarta
AFTER INSERT ON IntercambiosCartas
FOR EACH ROW
BEGIN
  UPDATE CartasUsuario
     SET disponibleParaTradeo = FALSE
   WHERE cartaUsuarioId = NEW.cartaUsuarioId;
END//

-- TRIG-5 · R2, R4 · RN-02, RN-04, RN-05
-- Controla los cambios de un intercambio:
--  · solo se permiten las transiciones de estado válidas
--    (un intercambio completado o rechazado ya no cambia - RN-04);
--  · para aceptarlo, cada participante debe aportar al menos una carta (RN-02);
--  · una valoración ya registrada no se puede cambiar (RN-05).
CREATE TRIGGER tValidarCambioIntercambio
BEFORE UPDATE ON Intercambios
FOR EACH ROW
BEGIN
  DECLARE vCartasOfertante INT;
  DECLARE vCartasReceptor INT;

  IF NEW.estado <> OLD.estado AND NOT (
       (OLD.estado = 'pendiente' AND NEW.estado IN ('aceptado', 'rechazado'))
    OR (OLD.estado = 'aceptado'  AND NEW.estado = 'enviado')
    OR (OLD.estado = 'enviado'   AND NEW.estado IN ('completado', 'disputa'))
    OR (OLD.estado = 'disputa'   AND NEW.estado IN ('completado', 'rechazado'))
  ) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RN-04: cambio de estado del intercambio no permitido';
  END IF;

  IF OLD.estado = 'pendiente' AND NEW.estado = 'aceptado' THEN
    SELECT COUNT(*) INTO vCartasOfertante
      FROM IntercambiosCartas ic
      JOIN CartasUsuario cu ON cu.cartaUsuarioId = ic.cartaUsuarioId
     WHERE ic.intercambioId = NEW.intercambioId
       AND cu.usuarioId = NEW.ofertanteId;

    SELECT COUNT(*) INTO vCartasReceptor
      FROM IntercambiosCartas ic
      JOIN CartasUsuario cu ON cu.cartaUsuarioId = ic.cartaUsuarioId
     WHERE ic.intercambioId = NEW.intercambioId
       AND cu.usuarioId = NEW.receptorId;

    IF vCartasOfertante = 0 OR vCartasReceptor = 0 THEN
      SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'RN-02: cada participante debe aportar al menos una carta';
    END IF;
  END IF;

  IF (OLD.valoracionOfertante IS NOT NULL
        AND NOT (NEW.valoracionOfertante <=> OLD.valoracionOfertante))
  OR (OLD.valoracionReceptor IS NOT NULL
        AND NOT (NEW.valoracionReceptor <=> OLD.valoracionReceptor)) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RN-05: la valoracion ya estaba registrada';
  END IF;
END//

-- TRIG-6 · R3 · RN-03, RN-04
-- Al completarse un intercambio, cada carta pasa al otro participante y
-- queda no disponible para tradeo (RN-04). Si se rechaza, las cartas
-- vuelven a estar disponibles (RN-03).
CREATE TRIGGER tResolverIntercambio
AFTER UPDATE ON Intercambios
FOR EACH ROW
BEGIN
  IF NEW.estado = 'completado' AND OLD.estado <> 'completado' THEN
    UPDATE CartasUsuario
       SET usuarioId = IF(usuarioId = NEW.ofertanteId, NEW.receptorId, NEW.ofertanteId),
           disponibleParaTradeo = FALSE
     WHERE cartaUsuarioId IN (SELECT cartaUsuarioId
                                FROM IntercambiosCartas
                               WHERE intercambioId = NEW.intercambioId);
  ELSEIF NEW.estado = 'rechazado' AND OLD.estado <> 'rechazado' THEN
    UPDATE CartasUsuario
       SET disponibleParaTradeo = TRUE
     WHERE cartaUsuarioId IN (SELECT cartaUsuarioId
                                FROM IntercambiosCartas
                               WHERE intercambioId = NEW.intercambioId);
  END IF;
END//

DELIMITER ;
