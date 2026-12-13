-- =====================================================================
--  Tienda TCG Pokémon - Grupo L3-ABS-1
--  2. Funciones y procedimientos (MariaDB)
--  Funciones que calculan los atributos derivados del modelo conceptual,
--  que no se almacenan en tablas para no introducir redundancia, y
--  procedimientos que recorren el ciclo de vida de un intercambio
--  (RG-03): proponer, aceptar/rechazar, enviar, completar y valorar.
--  Los procedimientos delegan en los triggers del script 4 el bloqueo
--  de cartas, la transferencia de propiedad y la validación de estados;
--  aquí solo se comprueban los permisos de cada participante y se
--  devuelven mensajes de error claros.
-- =====================================================================

DROP FUNCTION IF EXISTS fTotalPedido;
DROP FUNCTION IF EXISTS fReputacionTradeo;
DROP FUNCTION IF EXISTS fNumeroValoraciones;
DROP FUNCTION IF EXISTS fCartasDisponiblesTradeo;
DROP FUNCTION IF EXISTS fEsParticipante;

DROP PROCEDURE IF EXISTS pProponerIntercambio;
DROP PROCEDURE IF EXISTS pResponderIntercambio;
DROP PROCEDURE IF EXISTS pRegistrarEnvio;
DROP PROCEDURE IF EXISTS pCompletarIntercambio;
DROP PROCEDURE IF EXISTS pValorarIntercambio;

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

-- FUNC-3 · R4 {valoracionYReputacion} · RN-05
-- Número de valoraciones recibidas por el usuario. Acompaña a la
-- reputación: una media de 5.00 con 1 valoración no tiene el mismo peso
-- que con 30.
CREATE FUNCTION fNumeroValoraciones(p_usuarioId INT)
RETURNS INT
READS SQL DATA
BEGIN
  RETURN (SELECT COUNT(v.puntuacion)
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

-- FUNC-4 · R3 {cartaBloqueada} · RN-03
-- Número de cartas de la carpeta del usuario que están disponibles para
-- tradeo (las comprometidas en un intercambio activo ya figuran como no
-- disponibles).
CREATE FUNCTION fCartasDisponiblesTradeo(p_usuarioId INT)
RETURNS INT
READS SQL DATA
BEGIN
  RETURN (SELECT COUNT(*)
            FROM CartasUsuario
           WHERE usuarioId = p_usuarioId
             AND disponibleParaTradeo = TRUE);
END//

-- FUNC-5 · R2 {participantesYCartasValidos} · RN-02
-- TRUE si el usuario es el ofertante o el receptor del intercambio.
-- Se usa para que solo los participantes operen sobre un intercambio.
CREATE FUNCTION fEsParticipante(p_intercambioId INT, p_usuarioId INT)
RETURNS BOOLEAN
READS SQL DATA
BEGIN
  RETURN EXISTS (SELECT 1
                   FROM Intercambios
                  WHERE intercambioId = p_intercambioId
                    AND (ofertanteId = p_usuarioId OR receptorId = p_usuarioId));
END//

-- PROC-1 · R2, R3 · RN-02, RN-03
-- Crea un intercambio pendiente con una carta de cada parte y devuelve
-- su identificador. La operación es atómica: si algo falla (carta no
-- disponible, ya comprometida, etc.) no queda nada a medias.
-- Para añadir más cartas se insertan después en IntercambiosCartas
-- mientras el intercambio siga pendiente.
CREATE PROCEDURE pProponerIntercambio(
  IN  p_ofertanteId       INT,
  IN  p_receptorId        INT,
  IN  p_cartaOfertanteId  INT,
  IN  p_cartaReceptorId   INT,
  OUT p_intercambioId     INT
)
BEGIN
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    SET p_intercambioId = NULL;
    RESIGNAL;
  END;

  IF p_ofertanteId = p_receptorId THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RN-02: un usuario no puede proponerse un intercambio a si mismo';
  END IF;

  IF NOT EXISTS (SELECT 1 FROM CartasUsuario
                  WHERE cartaUsuarioId = p_cartaOfertanteId
                    AND usuarioId = p_ofertanteId) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RN-02: la carta del ofertante no le pertenece';
  END IF;

  IF NOT EXISTS (SELECT 1 FROM CartasUsuario
                  WHERE cartaUsuarioId = p_cartaReceptorId
                    AND usuarioId = p_receptorId) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RN-02: la carta del receptor no le pertenece';
  END IF;

  START TRANSACTION;

  INSERT INTO Intercambios (ofertanteId, receptorId)
  VALUES (p_ofertanteId, p_receptorId);
  SET p_intercambioId = LAST_INSERT_ID();

  -- Los triggers TRIG-2/3/4 validan las cartas y las bloquean
  INSERT INTO IntercambiosCartas (intercambioId, cartaUsuarioId)
  VALUES (p_intercambioId, p_cartaOfertanteId),
         (p_intercambioId, p_cartaReceptorId);

  COMMIT;
END//

-- PROC-2 · R2, R3 · RN-02, RN-03
-- El receptor acepta (p_aceptar = TRUE) o rechaza (FALSE) un intercambio
-- pendiente. Al rechazarlo, el trigger TRIG-6 libera las cartas.
CREATE PROCEDURE pResponderIntercambio(
  IN p_intercambioId  INT,
  IN p_usuarioId      INT,
  IN p_aceptar        BOOLEAN
)
BEGIN
  DECLARE vReceptor  INT;
  DECLARE vEstado    VARCHAR(15);

  IF p_aceptar IS NULL THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Debe indicarse si se acepta o se rechaza el intercambio';
  END IF;

  SELECT receptorId, estado INTO vReceptor, vEstado
    FROM Intercambios
   WHERE intercambioId = p_intercambioId;

  IF vReceptor IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El intercambio no existe';
  END IF;
  IF vReceptor <> p_usuarioId THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Solo el receptor puede aceptar o rechazar el intercambio';
  END IF;
  IF vEstado <> 'pendiente' THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Solo se puede responder a un intercambio pendiente';
  END IF;

  UPDATE Intercambios
     SET estado = IF(p_aceptar, 'aceptado', 'rechazado')
   WHERE intercambioId = p_intercambioId;
END//

-- PROC-3 · R6 {trackingParaCompletar} · RN-04
-- Un participante registra su código de envío postal. El primer código
-- pasa el intercambio de 'aceptado' a 'enviado'; el segundo solo se
-- registra. Un código ya registrado no se puede sustituir.
CREATE PROCEDURE pRegistrarEnvio(
  IN p_intercambioId  INT,
  IN p_usuarioId      INT,
  IN p_tracking       VARCHAR(40)
)
BEGIN
  DECLARE vOfertante  INT;
  DECLARE vReceptor   INT;
  DECLARE vEstado     VARCHAR(15);
  DECLARE vTrackingOf VARCHAR(40);
  DECLARE vTrackingRe VARCHAR(40);

  IF p_tracking IS NULL OR TRIM(p_tracking) = '' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El codigo de envio no puede estar vacio';
  END IF;

  SELECT ofertanteId, receptorId, estado, trackingOfertante, trackingReceptor
    INTO vOfertante, vReceptor, vEstado, vTrackingOf, vTrackingRe
    FROM Intercambios
   WHERE intercambioId = p_intercambioId;

  IF vOfertante IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El intercambio no existe';
  END IF;
  IF p_usuarioId <> vOfertante AND p_usuarioId <> vReceptor THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El usuario no participa en el intercambio';
  END IF;
  IF vEstado NOT IN ('aceptado', 'enviado') THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Solo se pueden registrar envios en un intercambio aceptado o enviado';
  END IF;
  IF (p_usuarioId = vOfertante AND vTrackingOf IS NOT NULL)
  OR (p_usuarioId = vReceptor  AND vTrackingRe IS NOT NULL) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ya has registrado tu codigo de envio';
  END IF;

  UPDATE Intercambios
     SET trackingOfertante = IF(p_usuarioId = ofertanteId, p_tracking, trackingOfertante),
         trackingReceptor  = IF(p_usuarioId = receptorId,  p_tracking, trackingReceptor),
         estado            = 'enviado'
   WHERE intercambioId = p_intercambioId;
END//

-- PROC-4 · R6 {trackingParaCompletar} · RN-04
-- Cualquiera de los participantes marca el intercambio como completado.
-- Requiere que esté enviado y que ambos códigos de envío estén
-- registrados. El trigger TRIG-6 transfiere las cartas a su nuevo dueño.
CREATE PROCEDURE pCompletarIntercambio(
  IN p_intercambioId  INT,
  IN p_usuarioId      INT
)
BEGIN
  DECLARE vEstado     VARCHAR(15);
  DECLARE vTrackingOf VARCHAR(40);
  DECLARE vTrackingRe VARCHAR(40);

  IF NOT fEsParticipante(p_intercambioId, p_usuarioId) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'El intercambio no existe o el usuario no participa en el';
  END IF;

  SELECT estado, trackingOfertante, trackingReceptor
    INTO vEstado, vTrackingOf, vTrackingRe
    FROM Intercambios
   WHERE intercambioId = p_intercambioId;

  IF vEstado <> 'enviado' THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RN-04: solo se puede completar un intercambio enviado';
  END IF;
  IF vTrackingOf IS NULL OR vTrackingRe IS NULL THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RN-04: faltan los codigos de envio de alguna de las partes';
  END IF;

  UPDATE Intercambios
     SET estado = 'completado'
   WHERE intercambioId = p_intercambioId;
END//

-- PROC-5 · R4 {valoracionYReputacion} · RN-05
-- Un participante valora (1 a 5) a la otra parte de un intercambio
-- completado, una sola vez. Devuelve la reputación y el número de
-- valoraciones actualizados del usuario valorado.
CREATE PROCEDURE pValorarIntercambio(
  IN p_intercambioId  INT,
  IN p_usuarioId      INT,
  IN p_puntuacion     INT
)
BEGIN
  DECLARE vOfertante  INT;
  DECLARE vReceptor   INT;
  DECLARE vEstado     VARCHAR(15);
  DECLARE vValOf      INT;
  DECLARE vValRe      INT;
  DECLARE vValorado   INT;

  IF p_puntuacion IS NULL OR p_puntuacion NOT BETWEEN 1 AND 5 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RN-05: la puntuacion debe estar entre 1 y 5';
  END IF;

  SELECT ofertanteId, receptorId, estado, valoracionOfertante, valoracionReceptor
    INTO vOfertante, vReceptor, vEstado, vValOf, vValRe
    FROM Intercambios
   WHERE intercambioId = p_intercambioId;

  IF vOfertante IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El intercambio no existe';
  END IF;
  IF p_usuarioId <> vOfertante AND p_usuarioId <> vReceptor THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El usuario no participa en el intercambio';
  END IF;
  IF vEstado <> 'completado' THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RN-05: solo se puede valorar un intercambio completado';
  END IF;
  IF (p_usuarioId = vOfertante AND vValOf IS NOT NULL)
  OR (p_usuarioId = vReceptor  AND vValRe IS NOT NULL) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RN-05: ya has valorado este intercambio';
  END IF;

  -- valoracionOfertante = lo que el ofertante da al receptor, y viceversa
  UPDATE Intercambios
     SET valoracionOfertante = IF(p_usuarioId = ofertanteId, p_puntuacion, valoracionOfertante),
         valoracionReceptor  = IF(p_usuarioId = receptorId,  p_puntuacion, valoracionReceptor)
   WHERE intercambioId = p_intercambioId;

  SET vValorado = IF(p_usuarioId = vOfertante, vReceptor, vOfertante);

  SELECT u.usuarioId,
         u.nombre,
         fReputacionTradeo(u.usuarioId)   AS reputacionTradeo,
         fNumeroValoraciones(u.usuarioId) AS numeroValoraciones
    FROM Usuarios u
   WHERE u.usuarioId = vValorado;
END//

DELIMITER ;

-- =====================================================================
--  Ejemplo de uso (ejecutar tras cargar el script 5): intercambio
--  completo entre Brock (3) y Dawn (5).
-- =====================================================================
-- CALL pProponerIntercambio(3, 5, 13, 21, @id);   -- Brock ofrece la carta 13, Dawn la 21
-- SELECT @id;
-- CALL pResponderIntercambio(@id, 5, TRUE);       -- Dawn acepta
-- CALL pRegistrarEnvio(@id, 3, 'CO-ES-0000000001');
-- CALL pRegistrarEnvio(@id, 5, 'CO-ES-0000000002');
-- CALL pCompletarIntercambio(@id, 5);             -- las cartas cambian de dueño
-- CALL pValorarIntercambio(@id, 3, 5);            -- Brock valora a Dawn
-- CALL pValorarIntercambio(@id, 5, 4);            -- Dawn valora a Brock
-- SELECT fNumeroValoraciones(3), fCartasDisponiblesTradeo(3), fEsParticipante(@id, 7);
