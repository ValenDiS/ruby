# Rubípticos

Sitio para jugar crípticos en español, hecho en Ruby on Rails 8.1 (TFI de TTPS opción Ruby, cursada 2026).

## Cómo levantar el proyecto

### Requisitos

- Ruby 3.3.14 (la versión de `.ruby-version`), instalado con rbenv, asdf o mise.
- Node.js 22 y Yarn 1, para compilar el CSS de Bootstrap.
- SQLite 3 (Rails lo usa por defecto, no hace falta configurar nada).
- Conexión a internet para la carga inicial del catálogo (ver «Catálogo de crípticos y sincronización»).

### Linux, macOS o WSL

```bash
bundle install
yarn install
bin/rails db:setup   # crea la base, sincroniza el catálogo y crea los usuarios de prueba
bin/dev              # levanta el servidor y recompila el CSS al guardar
```

### Windows (PowerShell)

Recomendamos usar WSL y seguir los pasos de arriba. Con Ruby instalado directamente en Windows ([RubyInstaller](https://rubyinstaller.org/)):

```powershell
bundle install
yarn install
ruby bin\rails db:setup
yarn build:css
ruby bin\rails server
```

En los dos casos el sitio queda en <http://localhost:3000> y el backend en <http://localhost:3000/admin> (usuarios de prueba en «Backend de administración»).

### Tests

```bash
bin/rails test          # tests de modelos, servicios y controladores
bin/rails test:system   # tests de sistema (necesitan Chrome)
```

Para las pruebas JavaScript del cronómetro, con Node.js 22:

```bash
npm run test:javascript
```

Este comando usa el ejecutor de pruebas incluido en Node, sin levantar Rails ni
necesitar Chrome. También se ejecuta con `bin/ci` y en GitHub Actions.

## Catálogo de crípticos y sincronización

El catálogo se trae de la API JSON de la cátedra ([ecorrons/cryptics-api](https://github.com/ecorrons/cryptics-api)) **por HTTP** y se guarda en la base. El juego siempre lee los crípticos de la base: la API solo se consulta al sincronizar.

La lógica está en el servicio `SincronizadorDeCripticos` (`app/services/sincronizador_de_cripticos.rb`). Lo usan:

- `bin/rails db:setup` / `bin/rails db:seed`, para la carga inicial (`db/seeds/cripticos.rb`);
- la tarea `cripticos:sincronizar`;
- el botón «Sincronizar ahora» del admin.

### Qué hace

1. Hace un GET a la URL de la fuente con un timeout de 10 s y sigue hasta 3 redirecciones.
2. Si falla la red, la respuesta no es 2xx o el JSON no tiene `version` y `cripticos`, **no toca nada** y registra la sincronización como `fallida`, con el error.
3. Si la `version` es igual a la de la última sincronización exitosa, registra `sin_cambios` y termina.
4. Dentro de una transacción, para cada críptico, identificado por su `id` de la fuente:
   - si no existe, lo crea;
   - si existe y cambió, lo actualiza;
   - si es igual, no hace nada. Por eso sincronizar dos veces lo mismo no cambia nada (es idempotente).
5. Un críptico inválido, o con el `id` repetido en el JSON, se saltea y se informa con su `id` y el motivo. Los demás se procesan igual.
6. Los crípticos que ya no vienen en la fuente **no se borran**, porque pueden tener partidas jugadas: se marcan `en_fuente: false`.
7. Cada sincronización queda en la tabla `sincronizaciones` con:
   - fecha;
   - usuario que la pidió;
   - URL y versión;
   - estado;
   - cantidad de creados, actualizados, desactivados y rechazados;
   - el detalle de los rechazados.

### Validaciones de un críptico

Están en el modelo `Criptico` y, las básicas, también en la base (NOT NULL, índice único en `id_fuente` y checks de `tipo` y `dificultad`):

- `enunciado`, `enumeracion`, `respuesta`, `tipo` y `dificultad` son obligatorios. `tipo` y `dificultad` tienen que ser valores conocidos.
- La enumeración, por ejemplo `(6)` o `(4,5)`, suma lo mismo que el largo de la respuesta, sin contar tildes, espacios ni signos.
- Cada definición, indicador y material aparece en el enunciado.
- Hay al menos una definición, y exactamente dos en una `doble_definicion`.
- Reglas por tipo, en `VerificadorDeCriptico`:
  - **oculta**: la respuesta está escrita de corrido en el material.
  - **anagrama**: el material tiene exactamente las mismas letras que la respuesta.
  - **iniciales** y **finales**: las primeras o últimas letras de las palabras del material forman la respuesta.

### Comandos

En Linux, macOS o WSL:

```bash
bin/rails cripticos:sincronizar                    # usa la URL configurada
bin/rails "cripticos:sincronizar[https://ecorrons.github.io/cryptics-api/v1/cryptics_with_errors.json]"
CRIPTICOS_URL=http://localhost:8000/v1/cryptics.json bin/rails db:seed
```

En Windows, con PowerShell:

```powershell
ruby bin\rails cripticos:sincronizar
ruby bin\rails "cripticos:sincronizar[https://ecorrons.github.io/cryptics-api/v1/cryptics_with_errors.json]"
$env:CRIPTICOS_URL = "http://localhost:8000/v1/cryptics.json"; ruby bin\rails db:seed
```

El botón «Sincronizar ahora» del admin usa siempre la URL guardada en **Configuración**. `db:seed` y la tarea rake usan, en orden de prioridad:

1. El argumento de la tarea rake.
2. La variable de entorno `CRIPTICOS_URL`.
3. La URL guardada en Configuración, que por defecto es `https://ecorrons.github.io/cryptics-api/v1/cryptics.json`.

`db:seed` necesita internet porque va a la API real. Para trabajar sin conexión:
1. Clonar `cryptics-api`.
2. Servirlo con WEBrick, como explica su README.
3. Apuntar `CRIPTICOS_URL` a ese servidor. Ajustar el puerto al que use.

### Prueba con el catálogo con errores

`cryptics_with_errors.json` sirve para comprobar que los errores se detectan e informan. Sobre una base vacía crea **1** críptico y rechaza **6**:

| id | motivo |
|---|---|
| cr-102 | la enumeración no coincide con la respuesta |
| cr-103 | el material no es anagrama de la respuesta |
| cr-104 | falta la respuesta |
| cr-105 | tipo y dificultad desconocidos |
| cr-101 (2.º) | id repetido en el catálogo |
| cr-107 | una definición no aparece en el enunciado |

Los tests del servicio no usan internet. Inyectan un cliente HTTP falso o levantan un servidor HTTP local, y leen copias del catálogo de `test/fixtures/files/`:

```bash
bin/rails test test/services/sincronizador_de_cripticos_test.rb test/models/criptico_test.rb test/models/sincronizacion_test.rb
```

### Estadísticas por críptico

`EstadisticasDeCriptico` (`app/services/estadisticas_de_criptico.rb`) calcula los datos que muestra el listado de crípticos del admin:

- **Veces jugado:** las partidas iniciadas, es decir, aquellas en las que el jugador tocó «Jugar».
- **Porcentaje resuelto:** las resueltas sobre las iniciadas. Las rendidas cuentan como jugadas, pero no como resueltas.
- **Tiempo promedio:** solo de las resueltas, entre `iniciado_at` y `resuelto_at`.

Hace una sola consulta agrupada para todos los crípticos del listado, así no hay N+1:

```ruby
estadisticas = EstadisticasDeCriptico.new(@cripticos).call
estadisticas[criptico.id].porcentaje_resuelto # => 66.7
```

### Decisiones de diseño

- **Dos flags: `activo` y `en_fuente`.**
  - `activo` lo maneja el admin a mano. `en_fuente` lo maneja la sincronización.
  - Un críptico que vuelve a aparecer en la API se reactiva solo, pero uno que el admin apagó no lo reactiva la sync.
  - Para jugar se usa `Criptico.jugables`, que exige los dos.
- **Un críptico que ya existía y llega inválido se rechaza y conserva su versión anterior.** No se desactiva, porque sí vino en la fuente.
- **Las sincronizaciones fallidas también se registran**, para tener el historial. No cuentan para decidir «Sin cambios».
- **Los fragmentos se comparan con el enunciado sin distinguir mayúsculas.** Así, «Al principio» al comienzo del enunciado coincide con «al principio» en la lista de indicadores. El resto del texto tiene que coincidir tal cual.
- **Enums guardados como texto** (`tipo`, `dificultad`, `estado`), con un check constraint en la base. Un valor desconocido da un error de validación, no una excepción.
- **Las reglas por tipo están en `VerificadorDeCriptico`**, como funciones puras, para testearlas y explicarlas aparte del modelo.
- **El cliente HTTP se puede inyectar en el servicio**, así se testea sin internet y sin gemas extra.

## Backend de administración

Se entra en `/admin` con email y contraseña. No hay registro público: el primer admin lo crea `bin/rails db:setup` (o `bin/rails db:seed`).

**Usuarios de prueba** (los crean los seeds):

| Rol | Email | Contraseña |
|---|---|---|
| Administrador | `admin@rubipticos.com` | `admin1234` |
| Editor de puntajes | `editor@rubipticos.com` | `editor1234` |

Las credenciales del admin se pueden cambiar con las variables de entorno `ADMIN_EMAIL` y `ADMIN_PASSWORD` al correr los seeds. Con el editor se puede probar que solo entra a *Puntajes* y que el resto del backend lo rechaza.

### Qué puede hacer cada rol

| Sección | Administrador | Editor de puntajes |
|---|---|---|
| Inicio (resumen y accesos directos según el rol) | ✅ | ✅ (solo Puntajes) |
| Puntajes (puntos por tipo y multiplicadores) | ✅ | ✅ |
| Crípticos (listado con filtros y estadísticas, activar/desactivar, elegir los del críptico del día) | ✅ | ❌ |
| Estadísticas de juego | ✅ | ❌ |
| Chatbot (nodos y opciones de la guía) | ✅ | ❌ |
| Configuración (URL de la fuente, texto de bienvenida) | ✅ | ❌ |
| Sincronización («Sincronizar ahora», historial e informe) | ✅ | ❌ |
| Jugadores (listado por puntos con racha, bloquear nombres, reiniciar la tabla) | ✅ | ❌ |
| Usuarios del backend (alta, edición, rol, desactivar) | ✅ | ❌ |

### Decisiones de diseño

- **Login con el generador de Rails 8** (`bin/rails g authentication`). El modelo queda como `User`, como lo genera Rails, con `rol` (`admin` o `editor_puntajes`) y `activo`, validados en el modelo y con un check constraint en la base. Se sacó el reset de contraseña porque no hay mailer.
- **Permisos en el servidor.** Todos los controladores del admin heredan de `Admin::BaseController`, que exige login y por defecto deja entrar solo al admin. Los que también usa el editor lo declaran con `permitir_roles :admin, :editor_puntajes`. Si un editor escribe a mano la URL de otra sección, lo redirige con un aviso.
- **Un usuario desactivado no puede entrar**, y si tenía una sesión abierta deja de valer.
- **Siempre queda al menos un admin activo**: el modelo no deja desactivar ni pasar a editor al último.
- **Los usuarios no se borran**, se desactivan.
- **La configuración es una sola fila** (`Configuracion.actual`), garantizada también con un check en la base.
- **«Sincronizar ahora» usa la URL guardada en Configuración** y llama al servicio `SincronizadorDeCripticos` del catálogo; el controlador no tiene lógica de sincronización.
- **Reiniciar la tabla no borra nada**: guarda la fecha en `Configuracion.tabla_reiniciada_at` y la tabla de posiciones cuenta solo las partidas resueltas después.
- **El admin elige qué crípticos pueden salir como críptico del día** (flag `elegible_dia`) desde el listado de crípticos, que además marca cuál toca hoy.
- **Las consultas del admin van en `app/queries`** (`ListadoDeJugadores`, `ResumenDelAdmin`) y en servicios (`FiltroDeCripticos`). El listado de jugadores calcula puntos y rachas de todos juntos, sin una consulta por jugador.

## Identidad del jugador y partidas

El sitio público no necesita login. Antes de jugar se elige un nombre de 3 a 20 caracteres,
único sin distinguir mayúsculas y sin espacios en los extremos. El navegador recuerda al
jugador mediante una cookie firmada con su token. Cambiar el nombre conserva el historial;
«Empezar como otro jugador» pide confirmación, crea una identidad nueva e invalida la anterior.

### Flujo de juego

1. Elegir dificultad asigna un críptico activo al azar que ese jugador todavía no haya jugado.
2. El enunciado se muestra y el tiempo comienza recién al presionar **Jugar**.
3. Volver a jugar retoma la partida abierta, con sus intentos, pistas y tiempo originales.
4. Hay hasta cinco intentos. El servidor compara respuestas sin tildes, espacios, signos ni
   diferencias de mayúsculas; conserva la diferencia entre Ñ y N.
5. Acertar guarda la resolución y los puntos calculados por `CalculadorDePuntaje`.
   Rendirse guarda cero puntos. Ambos cierres muestran la respuesta y la explicación.

### Las cuatro pistas

Las pistas son acumulativas y se piden en este orden:

| Nivel | Qué revela | Factor de pistas |
|---|---|---|
| 0 | Sin pistas | 1 |
| 1 | Tipo de críptico | 0,8 |
| 2 | Definiciones resaltadas en el enunciado | 0,6 |
| 3 | Indicadores y material resaltados, además de las definiciones | 0,4 |
| 4 | Texto de ayuda | 0,2 |

Si un críptico no tiene indicador, material o ayuda adicional, el nivel correspondiente lo
informa. Una doble definición resalta ambos fragmentos. Las pistas quedan guardadas en
`partidas.pistas_usadas`; cerrar la pestaña no las reinicia.

### Cómo está organizado

- **Ruta y controlador:** `POST /partidas/:id/pedir_pista` recibe el pedido. El controlador
  identifica al jugador y su partida, y elige la respuesta HTML o Turbo Stream.
- **Servicio:** `SolicitudDePista` verifica el estado y guarda únicamente la siguiente pista.
  Bloquea primero el jugador y después la partida, como el resto de las acciones del juego.
- **Pedidos repetidos:** el formulario envía `pistas_previas`. Si ya se consumió una pista
  desde ese estado, el servidor informa el cambio y devuelve el contador actualizado sin
  consumir otra. El cliente no puede elegir una pista futura ni fijar `pistas_usadas`.
- **Presentación:** un helper resalta los fragmentos revelados, escapando el texto y
  conservando las categorías cuando se superponen. El parcial muestra solo los niveles
  guardados; no precarga pistas futuras, respuesta ni explicación.
- **Turbo y Stimulus:** Turbo reemplaza únicamente el bloque de enunciado y pistas. El reloj
  de Stimulus y la respuesta que se está escribiendo quedan fuera de ese reemplazo.
  Sin Turbo, el mismo formulario funciona con HTML. El tiempo oficial siempre sale del servidor.

Pedir pistas no consume intentos ni reinicia el reloj. La operación se rechaza antes de
Jugar, en partidas ajenas, con una identidad retirada o bloqueada y después de terminar.
Se usa la columna y las restricciones existentes; no hace falta una migración.

### Verificación del juego

```bash
bin/rails test
bin/rails test:system test/system/pistas_de_partida_test.rb
```

Las pruebas de pistas cubren el orden, el límite, pedidos repetidos, permisos, el resaltado
seguro y la persistencia. La integración usa el calculador real para verificar el ejemplo
de 144 puntos. La prueba de sistema recorre el juego en Chrome y verifica que pedir una
pista conserve el elemento del reloj y la respuesta que se está escribiendo.

## Puntaje, rachas y críptico del día

### Cómo se calcula el puntaje

`CalculadorDePuntaje` (`app/services/calculador_de_puntaje.rb`) calcula los puntos de una partida resuelta. Lo llama `ProcesadorDeRespuesta` cuando el jugador acierta, y el resultado queda guardado en `partidas.puntos`.

```
puntos = base × tiempo × pistas × racha × críptico del día
```

| Factor | Cómo se calcula |
|---|---|
| Base | Puntos del tipo × multiplicador de la dificultad (se editan en el admin) |
| Tiempo | 1 si resolvió dentro del tiempo de referencia (fácil 60 s, medio 180 s, avanzado 300 s). Si tardó más, referencia ÷ segundos, sin bajar de 0,25 |
| Pistas | 1 − 0,20 por cada pista usada |
| Racha | 1 + 0,05 por cada día de racha contando hoy, hasta 1,5 |
| Críptico del día | 2 si era el críptico del día en la fecha en que se resolvió; si no, 1 |

Se redondea al entero más cercano. Una partida resuelta da como mínimo 10 puntos y una rendida da 0.

**Ejemplo del enunciado:** un anagrama medio (100 × 2 = 200), resuelto en 240 s (180 ÷ 240 = 0,75), con 1 pista (0,8) y 4 días de racha (1,2) da 200 × 0,75 × 0,8 × 1,2 = **144 puntos**. Está en `test/services/calculador_de_puntaje_test.rb`.

### Rachas

`CalculadorDeRacha` (`app/services/calculador_de_racha.rb`) cuenta los días seguidos en los que el jugador terminó al menos una partida:

- `actual`: la racha de hoy. Si hoy todavía no jugó, la de ayer sigue viva hasta medianoche.
- `contando_hoy`: la racha suponiendo que hoy juega. Es la que usa el puntaje.
- `mejor`: la racha más larga que tuvo, aunque ya se haya cortado.

Desde `Jugador` se usan como `racha_actual`, `mejor_racha` y `puntos_totales`. La pantalla **Mi racha** (`/mi-racha`) muestra los tres datos y avisa si todavía no jugó hoy.

### Críptico del día

Solo pueden salir como críptico del día los que tienen el flag `elegible_dia` y se pueden jugar (`Criptico.elegibles_del_dia`). Esos crípticos quedan **reservados**: «Jugar» no los reparte al azar (`AsignadorDePartidas` elige solo entre los que tienen `elegible_dia: false`), así nadie los juega antes de su día.

- El flag es local: no viene en el JSON de la API y el sincronizador no lo toca, así que una sincronización nunca pisa la elección del admin.
- El admin los marca o desmarca desde el listado de crípticos. Los crípticos nuevos arrancan sin marcar.
- Si todavía no hay ninguno reservado, los seeds reservan 3 por dificultad (los últimos por `id_fuente`). El resto queda para «Jugar».

`CripticoDelDia` (`app/services/criptico_del_dia.rb`) ordena los elegibles por `id_fuente` y elige el de la posición `fecha.jd % cantidad`. Así, todos los jugadores ven el mismo críptico en la misma fecha, y al día siguiente pasa al próximo de la lista.

La primera vez que se calcula una fecha, la elección se **guarda** en la tabla `elecciones_del_dia` (una fila por fecha, con índice único). Desde ahí esa fecha siempre devuelve el mismo críptico, aunque el admin marque o desmarque elegibles a mitad del día. La única excepción es que el admin **desactive** el de hoy: como ya no se puede jugar, se elige otro.

Resolverlo vale el doble. Cuenta el día en que se **empezó** a jugar (`iniciado_at`): si alguien arranca el del día a las 23:55 y lo resuelve a las 00:05, igual vale el doble.

Se juega desde la página **Críptico del día** (`/criptico-del-dia`), que está en el menú y en el inicio. Muestra solo la dificultad: ni el enunciado ni el tipo, porque el tipo es la primera pista y resta puntos. El botón «Jugar el críptico del día» usa `AsignadorDelCripticoDelDia`:

- si el jugador todavía no lo jugó, crea la partida con ese críptico y sigue el flujo normal (Jugar, responder, pistas);
- si ya lo había empezado, lo retoma;
- si ya lo jugó (aunque le haya tocado otro día al azar), no le da otro, porque cada críptico se juega una sola vez;
- si tiene otra partida abierta, le pide terminarla primero.

### Compartir por WhatsApp

Al terminar una partida aparece el botón «Compartir por WhatsApp». `TextoParaCompartir` (`app/services/texto_para_compartir.rb`) arma un mensaje con la dificultad, el tiempo, las pistas, los puntos y la racha, y lo manda a `https://api.whatsapp.com/send?text=...`. **El mensaje nunca incluye la respuesta ni el enunciado.**

### Decisiones de diseño

- **Agotar los intentos no cierra automáticamente la partida.** Después de cinco
  respuestas incorrectas, el jugador debe rendirse para ver la solución y empezar otra
  partida. Hasta entonces, la partida permanece en curso.
- **Los puntos se guardan en la partida al resolverla.** Si el admin cambia los puntos por tipo o los multiplicadores, las partidas ya resueltas no se recalculan.
- **El tiempo lo mide el servidor** con `iniciado_at` y `resuelto_at` (`Partida#segundos_jugados`). Lo que muestra el reloj del navegador no influye en el puntaje.
- **Rendirse también cuenta como día jugado** para la racha: el jugador jugó ese día aunque no lo haya resuelto.
- **La racha se calcula con el historial de partidas** y no se guarda en una columna. Así nunca queda desactualizada. Usa la fecha de Argentina (`config.time_zone`), por lo que jugar a las 23:30 cuenta para ese día.
- **El bonus de racha usa la racha contando hoy**, así todas las partidas del mismo día tienen el mismo bonus.
- **El críptico del día depende solo de la fecha**, sin azar ni datos del jugador. Se ordena por `id_fuente`, que es el mismo en cualquier base, en vez de por `id`.
- **No hay lógica de puntaje ni de racha en los controladores**: todo está en servicios con sus tests.

## Tabla de posiciones

La tabla se puede abrir desde el menú sin elegir un nombre. En «Esta semana» e «Histórico» sumamos los puntos que quedaron guardados al resolver cada partida. Si hay empate, queda arriba quien tardó menos en promedio. Las dos pestañas se pueden filtrar por dificultad y cuentan las resoluciones posteriores al último reinicio. La semana arranca el lunes a medianoche en Argentina.

En «Mejores rachas» tomamos la palabra «activa» del enunciado como el criterio de orden. La pestaña compara cuántos días seguidos lleva jugando cada jugador con racha vigente. Si terminó una partida ayer, puede mantener esa racha jugando hoy antes de medianoche. Para contar los días usamos la misma regla que en «Mi racha», donde rendirse también cuenta. La insignia muestra el récord personal, que se calcula con todo el historial.

`TablaDePosiciones` excluye a los jugadores bloqueados y asigna los puestos antes de recortar el top 20. Así, si quedaste 22.º, ves tu puesto al pie con la marca «Vos». [Consulta del ranking](app/queries/tabla_de_posiciones.rb)

## Estadísticas de juego

En **Admin → Estadísticas** se pueden ver los últimos 7, 30 o 90 días. Contamos las partidas que se iniciaron en ese período. Para el porcentaje por jugador dividimos las resueltas por las iniciadas, así que las rendidas y las que siguen en curso también cuentan en el total.

`EstadisticasDeJuego` hace una consulta agrupada por tipo y otra por jugador. Mostramos los resultados con barras HTML y los valores al lado. El controlador exige el rol de administrador. [Consulta de estadísticas](app/queries/estadisticas_de_juego.rb)

## Chatbot de reglas

«Cómo se juega» y el avatar flotante de abajo a la derecha abren el mismo chat sobre la página que estás usando. El endpoint de la guía solo devuelve contenido al Turbo Frame del panel. Cada tema es un nodo en la base y cada opción apunta al nodo que sigue. Los seeds cargan el recorrido inicial una vez, para que después se puedan editar los temas y botones desde el admin.

Stimulus agrega al chat una burbuja con la opción elegida y otra con la respuesta del asistente. Turbo Frame trae el tema y sus opciones. En `sessionStorage` guardamos las claves y las elecciones para retomar la conversación en la misma pestaña. Al reabrirla, Rails carga los temas del historial en conjunto y los vuelve a mostrar con los ejemplos que siguen siendo válidos para el catálogo activo. Desde un ejemplo podés elegir «Ver otros tipos» para volver directo al listado. [Controlador del panel](app/javascript/controllers/chatbot_controller.js)
