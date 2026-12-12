# Tienda TCG Pokemon

## Miembros del grupo L3-ABS-1

1. Portela Martín, Manuel
1. López Madejón, Alejandro
1. Gómez Astacio, Alejandro
1. Maria Denti, Gianpaolo

## 1. Introducción al problema

El Juego de Cartas Coleccionables Pokémon vive uno de sus mejores momentos: a marzo de 2026 se habían producido más de 85.000 millones de cartas, en 16 idiomas y en más de 90 países. El cliente del proyecto es una tienda física especializada en este juego, con una comunidad de coleccionistas, jugadores de torneo y compradores ocasionales. Actualmente la tienda solo vende en el local, controla el stock con una hoja de cálculo que se actualiza a mano y recibe las reservas por WhatsApp e Instagram, lo que provoca ventas de productos agotados y pedidos perdidos. Por su parte, los usuarios intercambian sus cartas repetidas en quedadas, grupos de mensajería y foros, sin un catálogo común que identifique cada carta, sin forma de saber si la otra persona es de fiar y sin seguimiento de los envíos. Esto da lugar a estafas, a cartas ofrecidas a varias personas a la vez y a discusiones sobre su estado de conservación.

Con el nuevo sistema, la tienda espera vender online con el stock siempre actualizado, registrar todos los pedidos con su estado y convertirse en el punto de referencia para intercambiar cartas de forma segura. Los usuarios esperan consultar un catálogo con todas las expansiones y cartas, registrar su colección en una carpeta virtual y marcar qué cartas ofrecen para intercambio. También quieren buscar quién tiene una carta concreta, proponerle un intercambio y seguir su estado y su envío hasta completarlo. Para generar confianza, cada usuario tendrá una reputación basada en las valoraciones de sus intercambios completados, y las cartas comprometidas en un trato quedarán bloqueadas para que nadie más pueda pedirlas.


<img width="687" height="321" alt="image" src="https://github.com/user-attachments/assets/8f24dc9e-2a5b-4c1d-b91a-097f5d6740ff" />



## 2. Glosario de términos

### 1. Usuario (Entrenador):

Atributos: ID_Usuario, Nombre, Email, Contraseña, Dirección_Envío, Reputación_Tradeo (puntuación de 1 a 5 estrellas basada en intercambios exitosos), Saldo_Monedero.

### 2. Producto_Tienda:

Atributos: ID_Producto, Nombre (ej. "Caja de Sobres Evoluciones en Paldea", "Funda de Pikachu"), Tipo (Sellado, Accesorio, Carta Suelta), Precio, Stock, Imagen.

Nota: Aquí está el inventario oficial que la tienda vende directamente.

### 3. Pedido:

Atributos: ID_Pedido, ID_Usuario (Clave Foránea), Fecha, Total, Estado (Pagado, Enviado, Entregado).

Relación: Se conecta a los Productos_Tienda mediante una tabla intermedia Detalle_Pedido (clásica de e-commerce).

### 4. Expansión (Set):

Atributos: ID_Expansion, Nombre (ej. "151", "Corona Estelar"), Fecha_Lanzamiento, Icono_Set, Legal_En_Torneos (Booleano).

### 5. Carta_Catálogo:

Atributos: ID_Carta, ID_Expansion (Clave Foránea), Nombre (ej. "Charizard ex"), Número_Colección (ej. "199/165"), Rareza (Común, Rara, Ilustración Especial), Tipo_Energía, URL_Imagen.

Nota: Esta tabla es un "diccionario" inmutable. Representa todas las cartas que existen en el juego, no a quién pertenecen.

### 6. Carta_Usuario (Inventario/Carpeta):

Atributos: ID_Carta_Fisica, ID_Usuario (Dueño actual), ID_Carta_Catalogo (Qué carta es), Estado_Conservación (Mint, Near Mint, Lightly Played, Damaged), Idioma, Disponible_Para_Tradeo (Booleano).

Nota: Esta es la instancia física real de la carta. Si un usuario tiene 3 Pikachus iguales, habrá 3 registros en esta tabla asignados a su ID.

### 7. Intercambio (Trade_Request):

Atributos: ID_Intercambio, ID_Usuario_Ofertante, ID_Usuario_Receptor, Estado_Tradeo (Pendiente, Aceptado, Rechazado, Enviado, Completado, Disputa), Fecha_Creación, Tracking_Ofertante (Código de envío postal), Tracking_Receptor.

Nota: Es la "cabecera" de la propuesta. Fulanito le propone un trato a Menganito.

### 8. Detalle_Intercambio (Trade_Items):

Atributos: ID_Detalle_Tradeo, ID_Intercambio (Clave Foránea), ID_Carta_Fisica (Clave Foránea).

Nota: Aquí se meten las cartas de la tabla Carta_Usuario que están en juego en ese trato. El sistema sabe de quién es cada carta cruzando la información con su dueño actual.


## 3. Visión general del sistema

### 3.1. Requisitos generales

RG-01 – Gestión de usuarios. El sistema deberá permitir registrar y gestionar a los usuarios (entrenadores), con sus datos personales, su dirección de envío, su saldo de monedero, su reputación de tradeo y su colección personal de cartas.

RG-02 – Gestión de la tienda online. El sistema deberá gestionar los productos que vende la tienda (producto sellado, accesorios y cartas sueltas), con su precio, su stock, el catálogo de referencia y los pedidos de los usuarios siempre actualizados.

RG-03 – Gestión de intercambios. El sistema deberá permitir a los usuarios proponer, aceptar o rechazar intercambios de cartas con otros usuarios, hacer su seguimiento hasta completarlos, incluyendo los códigos de envío, y realizar una valoración posterior para calcular la reputación del otro usuario.

### 3.2. Usuarios del sistema

1. Entrenador (usuario registrado). Es el usuario principal del sistema. Puede:
   
  -Consultar la tienda (productos, precios y disponibilidad), el catálogo de expansiones y cartas y las cartas que otros usuarios ofrecen para intercambio.
  
  -Comprar productos de la tienda y consultar el estado de sus pedidos.
  
  -Gestionar su carpeta virtual: registrar sus cartas e indicar su estado, su idioma y si están disponibles para intercambio.
  
  -Proponer intercambios a otros entrenadores, aceptar o rechazar los que recibe, registrar los códigos de envío y valorar a la otra parte al completarlos.
  
  -Consultar su saldo de monedero y su reputación de tradeo.
  
  Dentro de este rol hay tres perfiles típicos, que usan el sistema de forma distinta aunque tengan los mismos permisos:
  
    Coleccionista: busca completar expansiones y conseguir cartas raras concretas, así que usa sobre todo el catálogo y los intercambios.
    
    Jugador competitivo: construye mazos para torneos, así que le interesan las expansiones legales y conseguir cartas concretas rápido.
    
    Comprador ocasional: familias o jugadores nuevos que compran sobre todo producto sellado y accesorios.
    
2. Administrador. Es el dueño o un empleado de la tienda (el cliente del proyecto). Puede:
   
  -Gestionar el catálogo de expansiones y cartas, que solo él puede modificar.
  
  -Gestionar los productos de la tienda, sus precios y su stock.
  
  -Gestionar los pedidos y actualizar su estado (enviado, entregado).
  
  -Mediar en los intercambios en disputa y decidir cómo se resuelven.

## 4. Catálogo de requisitos

### 4.1. Requisitos funcionales

#### RF-01: Catálogo de productos de la tienda

Como cliente o visitante de la tienda quiero listar los productos disponibles filtrando por tipo (sellado, accesorio o carta suelta) y rango de precio, y ordenándolos por coste para encontrar artículos que se ajusten a mis intereses y presupuesto.

#### RF-02: Detalle de un producto

Como cliente o visitante quiero consultar la ficha detallada de un producto (nombre, precio, stock, imagen y, si es carta suelta, sus datos de catálogo, estado e idioma) para evaluar sus características exactas antes de añadirlo al carrito.

#### RF-03: Listado de expansiones (Sets)

Como coleccionista o jugador competitivo quiero listar las expansiones ordenadas por fecha de lanzamiento y poder filtrar las que son legales en torneos para conocer la cronología de las colecciones e identificar qué sets puedo usar en el formato competitivo actual.

#### RF-04: Cartas del catálogo por expansión

Como coleccionista o jugador quiero listar todas las cartas pertenecientes a una expansión concreta, ordenadas por su número de colección y filtradas por rareza o tipo de energía para explorar el contenido del set o buscar piezas específicas para mis mazos.

#### RF-05: Consulta de carpeta de usuario (Inventario)
Como usuario registrado quiero consultar la carpeta de un entrenador viendo todas sus cartas registradas con su estado de conservación, idioma y disponibilidad de tradeo para gestionar mi propia colección o explorar las cartas que otros usuarios poseen.

#### RF-06: Búsqueda de ejemplares para tradeo

Como usuario registrado quiero seleccionar una carta del catálogo y listar todos los ejemplares físicos que otros usuarios tienen disponibles para tradeo, viendo el nombre y reputación de su dueño ordenados por mejor reputación para proponer un intercambio al usuario más fiable.

#### RF-07: Historial de pedidos de un usuario

Como cliente registrado quiero listar todos mis pedidos realizados ordenados por fecha, visualizando el importe total y el estado actual para llevar un control de mis compras y hacer seguimiento de mis envíos.

#### RF-08: Detalle de un pedido

Como cliente registrado quiero consultar el desglose completo de un pedido (líneas de pedido, productos, cantidades, precios unitarios y total) para revisar la factura y verificar qué artículos exactos compré y a qué precio.

#### RF-09: Listado de intercambios (Tradeos)

Como usuario registrado quiero listar mis intercambios separando las ofertas que he propuesto de las que he recibido, y pudiendo filtrar por estado para gestionar eficazmente mis negociaciones pendientes y revisar mi historial de tratos.

#### RF-10: Detalle de un intercambio

Como usuario participante en un trato quiero consultar toda la información detallada de un intercambio (participantes, cartas aportadas por cada parte, estado, fecha, códigos de seguimiento postal y valoraciones) para verificar las condiciones del acuerdo, seguir el envío de las cartas y calificar la experiencia.

#### 4.1.1. Requisitos de información

**RI-01: Información de los usuarios**
Como administrador quiero que el sistema almacene la información de los entrenadores registrados (nombre, email, contraseña, dirección de envío, saldo de monedero y reputación de tradeo) para poder identificarlos, enviarles sus pedidos y gestionar sus intercambios.

**R.I.02. Información de los productos de la tienda**
Como administrador quiero que el sistema almacene los productos que vende la tienda (nombre, precio, stock e imagen) y su tipo (sellado, accesorio o carta suelta) para poder ofrecerlos a la venta online.

**R.I.03. Información de los pedidos**
Como entrenador quiero que el sistema almacene mis pedidos (número, fecha, total y estado) y los productos que incluye cada uno, con su cantidad y precio unitario, para poder consultar mis compras y su estado.


**R.I.04. Información de las expansiones**
Como entrenador quiero que el sistema almacene las expansiones del juego (nombre, fecha de lanzamiento, icono y si es legal en torneos) para poder consultar las cartas de cada una y saber cuáles puedo usar en torneo.

**R.I.05. Información del catálogo de cartas**
Como coleccionista quiero que el sistema almacene todas las cartas que existen (nombre, número de colección, rareza, tipo de energía e imagen) y la expansión a la que pertenecen para tener una referencia común con la que identificar cada carta.


**R.I.06. Información de la colección de cada usuario**
Como entrenador quiero que el sistema almacene las cartas físicas que tengo (qué carta del catálogo es, su estado de conservación, su idioma y si está disponible para intercambio) para gestionar mi colección y ofrecer mis cartas repetidas.

**R.I.07. Información de los intercambios**
Como entrenador quiero que el sistema almacene los intercambios que propongo o recibo (fecha de creación, estado, cartas incluidas, usuario ofertante, usuario receptor y códigos de envío de cada parte) para poder seguir cada trato hasta completarlo.

#### 4.1.2. Reglas de negocio

##### R.N.01. Stock suficiente
La cantidad de un producto en una línea de pedido no puede superar el stock disponible de ese producto en el momento de la compra. Al pagar el pedido, el stock se reduce en esa cantidad.

Prueba de aceptación

* Se comprueba que se puede crear un pedido cuando la cantidad pedida es menor o igual que el stock disponible.
* Se comprueba que el sistema rechaza un pedido cuya cantidad supera el stock, e informa al usuario del stock disponible.
* Se comprueba que, al pagar un pedido, el stock de cada producto se reduce exactamente en la cantidad comprada.
* Se comprueba que un producto con stock 0 aparece como agotado y no se puede añadir a un pedido.
* Se comprueba que si dos usuarios compran a la vez la última unidad, solo uno de los pedidos se completa.

##### R.N.02. Participantes y cartas válidos en un intercambio
El ofertante y el receptor de un intercambio deben ser usuarios distintos. Toda carta incluida debe pertenecer a uno de los dos, y cada uno debe aportar al menos una carta.

Prueba de aceptación

* Se comprueba que el sistema no permite que un usuario se proponga un intercambio a sí mismo.
* Se comprueba que el sistema no permite incluir en un intercambio una carta que no pertenece ni al ofertante ni al receptor.
* Se comprueba que el sistema no permite crear un intercambio en el que solo una de las partes aporta cartas.
* Se comprueba que se puede crear un intercambio válido con una o varias cartas de cada participante.

##### R.N.03. Bloqueo de cartas en intercambio
Solo se pueden añadir a un intercambio cartas marcadas como disponibles para tradeo. Mientras el intercambio esté pendiente, aceptado o enviado, sus cartas pasan a no disponibles y no pueden incluirse en otro intercambio. Si el intercambio se rechaza, vuelven a estar disponibles.

Prueba de aceptación

* Se comprueba que el sistema no permite incluir en un intercambio una carta marcada como no disponible para tradeo.
* Se comprueba que, al crear un intercambio, todas sus cartas pasan automáticamente a no disponibles.
* Se comprueba que una carta incluida en un intercambio pendiente, aceptado o enviado no aparece en los listados de cartas disponibles para tradeo.
* Se comprueba que el sistema rechaza un segundo intercambio que incluya una carta ya comprometida en otro intercambio activo.
* Se comprueba que, al rechazar un intercambio, todas sus cartas vuelven a estar disponibles para tradeo.

##### R.N.04. Transferencia de propiedad al completar un intercambio
Cuando un intercambio pasa a completado, cada carta pasa a ser propiedad del otro participante. Un intercambio solo puede marcarse como completado si ambos códigos de envío están registrados.

Prueba de aceptación

* Se comprueba que el sistema no permite marcar como completado un intercambio al que le falta alguno de los dos códigos de envío.
* Se comprueba que, al completar un intercambio, las cartas del ofertante pasan a la carpeta del receptor y viceversa.
* Se comprueba que, tras completarse, las cartas recibidas aparecen como no disponibles para tradeo en la carpeta de su nuevo dueño.
* Se comprueba que en un intercambio rechazado o en disputa ninguna carta cambia de dueño.
* Se comprueba que un intercambio completado ya no puede cambiar de estado.

##### R.N.05. Valoraciones y reputación
Cada participante solo puede valorar al otro, con una puntuación de 1 a 5, una vez el intercambio esté completado. La reputación de un usuario es la media de las valoraciones que ha recibido.

Prueba de aceptación

* Se comprueba que el sistema no permite valorar un intercambio que no está en estado completado.
* Se comprueba que el sistema rechaza valoraciones menores que 1 o mayores que 5.
* Se comprueba que un participante no puede valorar dos veces al otro en el mismo intercambio.
* Se comprueba que, tras una nueva valoración, la reputación del usuario valorado se recalcula como la media de todas sus valoraciones.
* Se comprueba que un usuario sin valoraciones aparece sin reputación, en lugar de con 0 estrellas.

### 4.2. Mapa de historias de usuario (opcional)

### 4.3. Requisitos no funcionales (opcional)

**R.N.F. 01. Título requisito no funcional**
Como [tipo de usuario]
quiero [servicio]
para [razón]

-- fin entregable 1 --

## 5. Modelo conceptual

### 5.1. Diagramas de clases UML

<img width="791" height="853" alt="modelo_conceptual_TCG" src="https://github.com/user-attachments/assets/c73bcdb9-e8a3-4843-90b3-b22c4c06cf88" />


### 5.2. Escenarios de prueba

#### Compra válida:
<img width="588" height="918" alt="escenario_prueba_TCG" src="https://github.com/user-attachments/assets/d53482ae-2eb5-42de-b938-891e0134d7a3" />

#### Stock insuficiente:
<img width="517" height="539" alt="escenario_prueba3_TCG" src="https://github.com/user-attachments/assets/8514dcc9-6132-4f8b-84c1-6d26c80eae97" />

#### Intercambio pendiente:
<img width="734" height="548" alt="image" src="https://github.com/user-attachments/assets/cd666405-dc9c-471b-aa62-bb8e7adeb8e7" />

#### Carta en dos intercambios:
<img width="956" height="354" alt="image" src="https://github.com/user-attachments/assets/5394273f-bee7-48b5-ac38-249c9cbb83e3" />

#### Intercambio completado:
<img width="730" height="674" alt="image" src="https://github.com/user-attachments/assets/635432f4-6932-4c79-a674-2ef49e075159" />

#### Itercambio completado invalido:
<img width="739" height="423" alt="image" src="https://github.com/user-attachments/assets/36779c0d-506e-4cab-8fc9-52e7cfd299ca" />


## 6. Matrices de trazabilidad

Matriz de trazabilidad entre los elementos del modelo conceptual y los requisitos de información (RI), las reglas de negocio (RN) y los requisitos funcionales (RF). Se divide en tres tablas con las mismas filas: entidades, asociaciones y restricciones.

### 6.1. Requisitos / Entidades

|        | Usuario | ProductoTienda | Sellado | Accesorio | CartaSuelta | Pedido | LineaPedido | Expansion | CartaCatalogo | CartaUsuario | Intercambio |
|:-------|:-------:|:--------------:|:-------:|:---------:|:-----------:|:------:|:-----------:|:---------:|:-------------:|:------------:|:-----------:|
| RI-01  | X       |                |         |           |             |        |             |           |               |              |             |
| RI-02  |         | X              | X       | X         | X           |        |             |           |               |              |             |
| RI-03  | X       | X              |         |           |             | X      | X           |           |               |              |             |
| RI-04  |         |                |         |           |             |        |             | X         |               |              |             |
| RI-05  |         |                |         |           |             |        |             | X         | X             |              |             |
| RI-06  | X       |                |         |           |             |        |             |           | X             | X            |             |
| RI-07  | X       |                |         |           |             |        |             |           |               | X            | X           |
| RN-01  |         | X              |         |           |             | X      | X           |           |               |              |             |
| RN-02  | X       |                |         |           |             |        |             |           |               | X            | X           |
| RN-03  |         |                |         |           |             |        |             |           |               | X            | X           |
| RN-04  | X       |                |         |           |             |        |             |           |               | X            | X           |
| RN-05  | X       |                |         |           |             |        |             |           |               |              | X           |
| RF-01  |         | X              | X       | X         | X           |        |             |           |               |              |             |
| RF-02  |         | X              | X       | X         | X           |        |             |           | X             |              |             |
| RF-03  |         |                |         |           |             |        |             | X         |               |              |             |
| RF-04  |         |                |         |           |             |        |             | X         | X             |              |             |
| RF-05  | X       |                |         |           |             |        |             |           | X             | X            |             |
| RF-06  | X       |                |         |           |             |        |             |           | X             | X            |             |
| RF-07  | X       |                |         |           |             | X      |             |           |               |              |             |
| RF-08  |         | X              |         |           |             | X      | X           |           |               |              |             |
| RF-09  | X       |                |         |           |             |        |             |           |               |              | X           |
| RF-10  | X       |                |         |           |             |        |             |           | X             | X            | X           |

### 6.2. Requisitos / Asociaciones

| Código | Asociación |
|:-------|:-----------|
| A1  | Usuario `realiza` Pedido |
| A2  | Pedido ◆ LineaPedido (composición) |
| A3  | LineaPedido `incluye` ProductoTienda |
| A4  | Generalización ProductoTienda → Sellado, Accesorio, CartaSuelta |
| A5  | Sellado `perteneceA` Expansion |
| A6  | CartaSuelta `esEjemplarDe` CartaCatalogo |
| A7  | Expansion ◆ CartaCatalogo (composición) |
| A8  | Usuario `posee` CartaUsuario |
| A9  | CartaUsuario `esEjemplarDe` CartaCatalogo |
| A10 | Usuario (ofertante) `propone` Intercambio |
| A11 | Usuario (receptor) `recibe` Intercambio |
| A12 | Intercambio `incluye` CartaUsuario |

|        | A1 | A2 | A3 | A4 | A5 | A6 | A7 | A8 | A9 | A10 | A11 | A12 |
|:-------|:--:|:--:|:--:|:--:|:--:|:--:|:--:|:--:|:--:|:---:|:---:|:---:|
| RI-01  |    |    |    |    |    |    |    |    |    |     |     |     |
| RI-02  |    |    |    | X  | X  | X  |    |    |    |     |     |     |
| RI-03  | X  | X  | X  |    |    |    |    |    |    |     |     |     |
| RI-04  |    |    |    |    |    |    |    |    |    |     |     |     |
| RI-05  |    |    |    |    |    |    | X  |    |    |     |     |     |
| RI-06  |    |    |    |    |    |    |    | X  | X  |     |     |     |
| RI-07  |    |    |    |    |    |    |    |    |    | X   | X   | X   |
| RN-01  |    | X  | X  |    |    |    |    |    |    |     |     |     |
| RN-02  |    |    |    |    |    |    |    | X  |    | X   | X   | X   |
| RN-03  |    |    |    |    |    |    |    |    |    |     |     | X   |
| RN-04  |    |    |    |    |    |    |    | X  |    | X   | X   | X   |
| RN-05  |    |    |    |    |    |    |    |    |    | X   | X   |     |
| RF-01  |    |    |    | X  |    |    |    |    |    |     |     |     |
| RF-02  |    |    |    | X  |    | X  |    |    |    |     |     |     |
| RF-03  |    |    |    |    |    |    |    |    |    |     |     |     |
| RF-04  |    |    |    |    |    |    | X  |    |    |     |     |     |
| RF-05  |    |    |    |    |    |    |    | X  | X  |     |     |     |
| RF-06  |    |    |    |    |    |    |    | X  | X  |     |     |     |
| RF-07  | X  |    |    |    |    |    |    |    |    |     |     |     |
| RF-08  |    | X  | X  |    |    |    |    |    |    |     |     |     |
| RF-09  |    |    |    |    |    |    |    |    |    | X   | X   |     |
| RF-10  |    |    |    |    |    |    |    |    | X  | X   | X   | X   |

### 6.3. Requisitos / Restricciones

| Código | Restricción |
|:-------|:------------|
| R1 | {stockSuficiente} La cantidad de una línea de pedido no supera el stock del producto |
| R2 | {participantesYCartasValidos} Ofertante y receptor distintos; cada uno aporta al menos una carta propia |
| R3 | {cartaBloqueada} Solo cartas disponibles; una carta no está en dos intercambios activos |
| R4 | {valoracionYReputacion} Valoraciones de 1 a 5 solo en intercambios completados; reputación = media |
| R5 | {totalPedido} total = Σ cantidad × precioUnitario |
| R6 | {trackingParaCompletar} Un intercambio completado tiene los dos códigos de envío |
| R7 | {completa, disjunta} Todo producto es exactamente de un tipo |

|        | R1 | R2 | R3 | R4 | R5 | R6 | R7 |
|:-------|:--:|:--:|:--:|:--:|:--:|:--:|:--:|
| RI-01  |    |    |    | X  |    |    |    |
| RI-02  |    |    |    |    |    |    | X  |
| RI-03  |    |    |    |    | X  |    |    |
| RI-04  |    |    |    |    |    |    |    |
| RI-05  |    |    |    |    |    |    |    |
| RI-06  |    |    |    |    |    |    |    |
| RI-07  |    | X  |    |    |    | X  |    |
| RN-01  | X  |    |    |    |    |    |    |
| RN-02  |    | X  |    |    |    |    |    |
| RN-03  |    |    | X  |    |    |    |    |
| RN-04  |    |    |    |    |    | X  |    |
| RN-05  |    |    |    | X  |    |    |    |
| RF-01  |    |    |    |    |    |    | X  |
| RF-02  |    |    |    |    |    |    | X  |
| RF-03  |    |    |    |    |    |    |    |
| RF-04  |    |    |    |    |    |    |    |
| RF-05  |    |    |    |    |    |    |    |
| RF-06  |    |    | X  | X  |    |    |    |
| RF-07  |    |    |    |    | X  |    |    |
| RF-08  |    |    |    |    | X  |    |    |
| RF-09  |    |    |    |    |    |    |    |
| RF-10  |    |    |    | X  |    | X  |    |


## 7. Modelo relacional en 3FN

Relaciones obtenidas al transformar el modelo conceptual. Notación: la clave primaria va <ins>subrayada</ins>, las claves ajenas en *cursiva* con la tabla a la que apuntan, y las claves alternativas se indican como AK.

**Usuarios**(<ins>usuarioId</ins>, nombre, email, contrasena, direccionEnvio, saldoMonedero)
- AK: email

**Expansiones**(<ins>expansionId</ins>, nombre, fechaLanzamiento, icono, legalEnTorneos)
- AK: nombre

**CartasCatalogo**(<ins>cartaCatalogoId</ins>, *expansionId*, nombre, numeroColeccion, rareza, tipoEnergia)
- FK: expansionId → Expansiones (borrado en cascada, por ser composición)
- AK: (expansionId, numeroColeccion)

**ProductosTienda**(<ins>productoId</ins>, nombre, precio, stock, imagen, tipo, numeroSobres, *expansionId*, categoria, *cartaCatalogoId*, estadoConservacion, idioma)
- FK: expansionId → Expansiones (solo productos sellados, opcional)
- FK: cartaCatalogoId → CartasCatalogo (solo cartas sueltas)
- tipo ∈ {sellado, accesorio, cartaSuelta}

**Pedidos**(<ins>pedidoId</ins>, *usuarioId*, numero, fecha, estado)
- FK: usuarioId → Usuarios
- AK: numero

**LineasPedido**(<ins>lineaPedidoId</ins>, *pedidoId*, *productoId*, cantidad, precioUnitario)
- FK: pedidoId → Pedidos (borrado en cascada, por ser composición)
- FK: productoId → ProductosTienda
- AK: (pedidoId, productoId)

**CartasUsuario**(<ins>cartaUsuarioId</ins>, *usuarioId*, *cartaCatalogoId*, estadoConservacion, idioma, disponibleParaTradeo)
- FK: usuarioId → Usuarios
- FK: cartaCatalogoId → CartasCatalogo

**Intercambios**(<ins>intercambioId</ins>, *ofertanteId*, *receptorId*, fechaCreacion, estado, trackingOfertante, trackingReceptor, valoracionOfertante, valoracionReceptor)
- FK: ofertanteId → Usuarios
- FK: receptorId → Usuarios

**IntercambiosCartas**(<ins>*intercambioId*, *cartaUsuarioId*</ins>)
- FK: intercambioId → Intercambios (borrado en cascada)
- FK: cartaUsuarioId → CartasUsuario

**Decisiones de la transformación**

- **Claves primarias.** El modelo conceptual no tiene identificadores, así que cada tabla recibe una clave primaria artificial (`...Id`, autoincremental). Los identificadores naturales del dominio (email, nombre de la expansión, número de pedido y la pareja expansión + número de colección) se conservan como claves alternativas.
- **Asociaciones uno a muchos y composiciones.** Se transforman en una clave ajena en la tabla del lado «muchos». Las composiciones (Pedido ◆ LineaPedido y Expansion ◆ CartaCatalogo) usan `ON DELETE CASCADE`, porque una parte no existe sin su todo.
- **Asociación muchos a muchos.** Intercambio `incluye` CartaUsuario (`*` a `2..*`) se transforma en la tabla IntercambiosCartas, cuya clave primaria es la pareja de claves ajenas.
- **Asociaciones con roles.** Las dos asociaciones entre Usuario e Intercambio dan lugar a dos claves ajenas, una por rol: `ofertanteId` y `receptorId`.
- **Atributos derivados.** `Pedido./total` y `Usuario./reputacionTradeo` no se almacenan. Guardarlos sería redundante y podría quedar desactualizado, así que se calculan con las funciones `fTotalPedido` y `fReputacionTradeo` (script 2).
- **Orden de las líneas.** La restricción `{ordered}` de las líneas de pedido se conserva con `lineaPedidoId`, que es autoincremental y refleja el orden de inserción.

**Justificación de la 3FN**

- **1FN:** todos los atributos son atómicos. Las listas, como las cartas de un intercambio, se han llevado a una tabla propia.
- **2FN:** todas las claves primarias son simples, salvo la de IntercambiosCartas, que no tiene atributos fuera de la clave. Por tanto, ningún atributo depende de solo una parte de la clave.
- **3FN:** en cada tabla, los atributos no clave dependen solo de la clave primaria y no hay dependencias transitivas. Los dos casos que podrían parecerlo no lo son:
  - **`LineasPedido.precioUnitario`** no depende transitivamente de `productoId`. Guarda el precio en el momento de la compra, que puede ser distinto del precio actual del producto.
  - **Las columnas propias de cada tipo de producto en `ProductosTienda`** (`numeroSobres`, `categoria`, `cartaCatalogoId`…) dependen de `productoId`, no de `tipo`. El tipo solo determina cuáles de ellas están rellenas.

**Restricciones de multiplicidad mínima no expresables en el modelo relacional.** Que un pedido tenga al menos una línea (`1..*`) y que una expansión tenga al menos una carta (`1..*`) no se pueden imponer con claves ajenas. Se garantizan desde los procedimientos que crean pedidos y expansiones. En los intercambios, la multiplicidad `2..*` sí se controla con el trigger TRIG-5: un intercambio no puede aceptarse si alguna de las dos partes no aporta al menos una carta.

### 7.1. Justificación de la estrategia de transformación de jerarquías

El modelo conceptual tiene una jerarquía: **ProductoTienda** (abstracta) con las subclases **Sellado**, **Accesorio** y **CartaSuelta**, con la restricción `{completa, disjunta}`.

Se ha elegido la estrategia de **una sola tabla para toda la jerarquía** (`ProductosTienda`), con un atributo discriminante `tipo`. Los motivos son:

1. **LineaPedido se asocia con la superclase.** Una línea de pedido puede incluir cualquier tipo de producto. Con una sola tabla basta con una clave ajena (`productoId`). Con una tabla por subclase harían falta tres claves ajenas opcionales en LineasPedido, o no podría garantizarse la integridad referencial.
2. **Las subclases tienen pocos atributos propios.** Sellado añade uno (`numeroSobres`) y una asociación, Accesorio uno (`categoria`) y CartaSuelta dos (`estadoConservacion`, `idioma`) y una asociación. Los valores nulos que genera la tabla única son pocos.
3. **Las consultas más frecuentes recorren todos los productos.** El catálogo de la tienda filtrado por tipo y precio (RF-01) y el detalle de un producto (RF-02) se resuelven sin uniones (JOIN).
4. **Las restricciones de la jerarquía se pueden declarar.** Al ser `{completa, disjunta}`, todo producto pertenece exactamente a una subclase. Esto se garantiza con:
   - `tipo` como `ENUM(...) NOT NULL`, que toma un único valor (disjunta) y siempre tiene uno (completa);
   - el CHECK `ck_producto_tipo` (CONST-8), que obliga a rellenar las columnas de la subclase indicada por `tipo` y deja a NULL las de las otras.

**Estrategias descartadas:**

- **Una tabla por clase (superclase + subclases).** Requiere uniones (JOIN) en casi todas las consultas, y la restricción `{disjunta}` (que un mismo producto no esté en dos tablas de subclase) no puede declararse sin triggers.
- **Una tabla por subclase.** Es posible porque la jerarquía es completa y la superclase abstracta, pero rompe la clave ajena única desde LineasPedido.

## 8. Matriz de trazabilidad MC/SQL

Relación entre los elementos del modelo conceptual y los elementos SQL que los implementan:

- **TABLA:** tablas del script `1.scripts_tablas_restricciones.sql`.
- **CONST:** restricciones declarativas del mismo script. Cada una lleva su código en un comentario.
- **TRIG:** triggers del script `4.scripts_triggers.sql`.
- **FUNC:** funciones del script `2.scripts_funciones_procedimientos.sql`.

Las claves primarias no se listan aparte: cada una va con su tabla.

| Código | Elemento SQL | Tipo |
|:-------|:-------------|:-----|
| TABLA-1 | Usuarios | Tabla |
| TABLA-2 | Expansiones | Tabla |
| TABLA-3 | CartasCatalogo | Tabla |
| TABLA-4 | ProductosTienda | Tabla |
| TABLA-5 | Pedidos | Tabla |
| TABLA-6 | LineasPedido | Tabla |
| TABLA-7 | CartasUsuario | Tabla |
| TABLA-8 | Intercambios | Tabla |
| TABLA-9 | IntercambiosCartas | Tabla |
| CONST-1 | uq_usuario_email | UNIQUE |
| CONST-2 | ck_usuario_saldo | CHECK |
| CONST-3 | uq_expansion_nombre | UNIQUE |
| CONST-4 | fk_cartacat_expansion | FOREIGN KEY |
| CONST-5 | uq_cartacat_numero | UNIQUE |
| CONST-6 | ck_producto_precio | CHECK |
| CONST-7 | ck_producto_stock | CHECK |
| CONST-8 | ck_producto_tipo | CHECK |
| CONST-9 | fk_producto_expansion | FOREIGN KEY |
| CONST-10 | fk_producto_cartacat | FOREIGN KEY |
| CONST-11 | fk_pedido_usuario | FOREIGN KEY |
| CONST-12 | uq_pedido_numero | UNIQUE |
| CONST-13 | fk_linea_pedido | FOREIGN KEY |
| CONST-14 | fk_linea_producto | FOREIGN KEY |
| CONST-15 | ck_linea_cantidad | CHECK |
| CONST-16 | ck_linea_precio | CHECK |
| CONST-17 | uq_linea_producto | UNIQUE |
| CONST-18 | fk_cartausr_usuario | FOREIGN KEY |
| CONST-19 | fk_cartausr_cartacat | FOREIGN KEY |
| CONST-20 | fk_interc_ofertante | FOREIGN KEY |
| CONST-21 | fk_interc_receptor | FOREIGN KEY |
| CONST-22 | ck_interc_participantes | CHECK |
| CONST-23 | ck_interc_valoraciones | CHECK |
| CONST-24 | ck_interc_valoracion_completado | CHECK |
| CONST-25 | ck_interc_tracking | CHECK |
| CONST-26 | fk_ic_intercambio | FOREIGN KEY |
| CONST-27 | fk_ic_carta | FOREIGN KEY |
| TRIG-1 | tStockLineaPedido | Trigger BEFORE INSERT ON LineasPedido |
| TRIG-2 | tCartaDeParticipante | Trigger BEFORE INSERT ON IntercambiosCartas |
| TRIG-3 | tCartaDisponible | Trigger BEFORE INSERT ON IntercambiosCartas |
| TRIG-4 | tBloquearCarta | Trigger AFTER INSERT ON IntercambiosCartas |
| TRIG-5 | tValidarCambioIntercambio | Trigger BEFORE UPDATE ON Intercambios |
| TRIG-6 | tResolverIntercambio | Trigger AFTER UPDATE ON Intercambios |
| FUNC-1 | fTotalPedido | Función |
| FUNC-2 | fReputacionTradeo | Función |

### 8.1. Elementos SQL / Entidades

|         | Usuario | ProductoTienda | Sellado | Accesorio | CartaSuelta | Pedido | LineaPedido | Expansion | CartaCatalogo | CartaUsuario | Intercambio |
|:--------|:-------:|:--------------:|:-------:|:---------:|:-----------:|:------:|:-----------:|:---------:|:-------------:|:------------:|:-----------:|
| TABLA-1 | X |   |   |   |   |   |   |   |   |   |   |
| TABLA-2 |   |   |   |   |   |   |   | X |   |   |   |
| TABLA-3 |   |   |   |   |   |   |   |   | X |   |   |
| TABLA-4 |   | X | X | X | X |   |   |   |   |   |   |
| TABLA-5 |   |   |   |   |   | X |   |   |   |   |   |
| TABLA-6 |   |   |   |   |   |   | X |   |   |   |   |
| TABLA-7 |   |   |   |   |   |   |   |   |   | X |   |
| TABLA-8 |   |   |   |   |   |   |   |   |   |   | X |
| CONST-1 | X |   |   |   |   |   |   |   |   |   |   |
| CONST-2 | X |   |   |   |   |   |   |   |   |   |   |
| CONST-3 |   |   |   |   |   |   |   | X |   |   |   |
| CONST-5 |   |   |   |   |   |   |   |   | X |   |   |
| CONST-6 |   | X |   |   |   |   |   |   |   |   |   |
| CONST-7 |   | X |   |   |   |   |   |   |   |   |   |
| CONST-12 |  |   |   |   |   | X |   |   |   |   |   |
| CONST-15 |  |   |   |   |   |   | X |   |   |   |   |
| CONST-16 |  |   |   |   |   |   | X |   |   |   |   |
| CONST-17 |  |   |   |   |   |   | X |   |   |   |   |
| FUNC-1  |   |   |   |   |   | X |   |   |   |   |   |
| FUNC-2  | X |   |   |   |   |   |   |   |   |   |   |

### 8.2. Elementos SQL / Asociaciones

Los códigos A1–A12 son los de la sección 6.2.

|          | A1 | A2 | A3 | A4 | A5 | A6 | A7 | A8 | A9 | A10 | A11 | A12 |
|:---------|:--:|:--:|:--:|:--:|:--:|:--:|:--:|:--:|:--:|:---:|:---:|:---:|
| TABLA-4  |    |    |    | X  |    |    |    |    |    |     |     |     |
| TABLA-9  |    |    |    |    |    |    |    |    |    |     |     | X   |
| CONST-4  |    |    |    |    |    |    | X  |    |    |     |     |     |
| CONST-8  |    |    |    | X  |    |    |    |    |    |     |     |     |
| CONST-9  |    |    |    |    | X  |    |    |    |    |     |     |     |
| CONST-10 |    |    |    |    |    | X  |    |    |    |     |     |     |
| CONST-11 | X  |    |    |    |    |    |    |    |    |     |     |     |
| CONST-13 |    | X  |    |    |    |    |    |    |    |     |     |     |
| CONST-14 |    |    | X  |    |    |    |    |    |    |     |     |     |
| CONST-18 |    |    |    |    |    |    |    | X  |    |     |     |     |
| CONST-19 |    |    |    |    |    |    |    |    | X  |     |     |     |
| CONST-20 |    |    |    |    |    |    |    |    |    | X   |     |     |
| CONST-21 |    |    |    |    |    |    |    |    |    |     | X   |     |
| CONST-26 |    |    |    |    |    |    |    |    |    |     |     | X   |
| CONST-27 |    |    |    |    |    |    |    |    |    |     |     | X   |
| TRIG-5   |    |    |    |    |    |    |    |    |    |     |     | X   |

### 8.3. Elementos SQL / Restricciones del MC y reglas de negocio

Los códigos R1–R7 son los de la sección 6.3.

|          | R1 | R2 | R3 | R4 | R5 | R6 | R7 | RN-01 | RN-02 | RN-03 | RN-04 | RN-05 |
|:---------|:--:|:--:|:--:|:--:|:--:|:--:|:--:|:-----:|:-----:|:-----:|:-----:|:-----:|
| CONST-8  |    |    |    |    |    |    | X  |       |       |       |       |       |
| CONST-22 |    | X  |    |    |    |    |    |       | X     |       |       |       |
| CONST-23 |    |    |    | X  |    |    |    |       |       |       |       | X     |
| CONST-24 |    |    |    | X  |    |    |    |       |       |       |       | X     |
| CONST-25 |    |    |    |    |    | X  |    |       |       |       | X     |       |
| TRIG-1   | X  |    |    |    |    |    |    | X     |       |       |       |       |
| TRIG-2   |    | X  |    |    |    |    |    |       | X     |       |       |       |
| TRIG-3   |    |    | X  |    |    |    |    |       |       | X     |       |       |
| TRIG-4   |    |    | X  |    |    |    |    |       |       | X     |       |       |
| TRIG-5   |    | X  |    | X  |    |    |    |       | X     |       | X     | X     |
| TRIG-6   |    |    | X  |    |    |    |    |       |       | X     | X     |       |
| FUNC-1   |    |    |    |    | X  |    |    |       |       |       |       |       |
| FUNC-2   |    |    |    | X  |    |    |    |       |       |       |       | X     |

Cada restricción del modelo conceptual (R1–R7) y cada regla de negocio (RN-01 a RN-05) queda implementada por al menos un elemento SQL.



