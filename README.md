# UDIT Chat Demo

Demo didáctica de un chat grupal en tiempo real para el Proyecto Integrado IT
(UDIT FP, 2.º DAM, módulo PSP).

Un servidor en Java recibe los mensajes de varios clientes a la vez y los
reparte a todos los que están en la misma conversación. Los mensajes se guardan
en MongoDB y la app en Flutter funciona en el navegador y en Android.

- **Servidor en la nube:** `wss://reto05-chat-demo-urbh.onrender.com`
- **Diseño completo:** [docs/diseno-chat.md](docs/diseno-chat.md)

## Estructura

```text
chat/     servidor en Java (Maven, paquete es.udit.chat)
app/      cliente en Flutter
landing/  página de entrada: acceso al chat web y descarga del APK
docs/     documentación; diseno-chat.md es la referencia del diseño
```

## Tecnologías

| Parte | Tecnología |
| --- | --- |
| Servidor | Java 17, Maven, Gson (JSON), Java-WebSocket |
| Persistencia | MongoDB (driver síncrono), configuración con dotenv |
| Pruebas | JUnit 5 |
| Cliente | Flutter con `web_socket_channel` |
| Despliegue | Docker en Render (plan gratuito) |

## Cómo funciona

Cliente y servidor se hablan con mensajes JSON. Cada mensaje lleva un campo
`evento` que dice qué es:

| Evento | Dirección | Para qué sirve |
| --- | --- | --- |
| `UNIRSE` | cliente → servidor | Entrar en una conversación |
| `ENVIAR` | cliente → servidor | Enviar un texto |
| `HISTORIAL` | servidor → cliente | Últimos 50 mensajes al entrar |
| `MENSAJE` | servidor → cliente | Un mensaje nuevo para todos los conectados |
| `ERROR` | servidor → cliente | Algo ha ido mal (`FORMATO_INVALIDO`, `MENSAJE_INVALIDO`, `NO_PARTICIPANTE`) |

```json
{ "evento": "ENVIAR", "conversacionId": "con-general", "texto": "Hola" }
```

El servidor pone el `id` y la fecha de cada mensaje. Así el orden no depende
del reloj de cada móvil.

El **transporte va aislado del protocolo**: la misma lógica funciona por TCP
(`ServidorChat`, un hilo por cliente) y por WebSocket (`ServidorWebSocket`).

### Clases principales

| Clase | Responsabilidad |
| --- | --- |
| `ServidorChat` | Servidor TCP: acepta conexiones y crea un manejador para cada una |
| `ManejadorConexion` | Atiende a un cliente TCP en su propio hilo |
| `ServidorWebSocket` | Servidor WebSocket: el que se usa con la app y en Render |
| `GestorConversaciones` | Sabe quién está en cada conversación y reparte los mensajes |
| `Protocolo` | Convierte entre JSON y objetos, y valida los mensajes |
| `Mensaje` | Los datos de un mensaje |
| `RepositorioMensajes` | Dónde se guardan los mensajes: en MongoDB o, si no hay, en memoria |

## Requisitos

- Java 17 y Maven
- Flutter (solo para la app)
- Una base de datos MongoDB (opcional; sin ella los mensajes solo viven en memoria)

## Configuración

La cadena de conexión de MongoDB **nunca va en el código ni en Git**. Se lee de
una variable de entorno. En local, crea el archivo `chat/.env` (ya está en
`.gitignore`):

```bash
MONGODB_URI=mongodb+srv://<usuario>:<contraseña>@<cluster>/
```

Si no existe, el servidor arranca igual y guarda los mensajes solo en memoria.
El puerto se lee de `PORT` y, si no está definida, se usa el 8080.

## Ejecutar en local

### 1. Servidor WebSocket

Desde la carpeta `chat`:

```text
mvn -q compile dependency:copy-dependencies -DincludeScope=runtime
java -cp "target/classes;target/dependency/*" es.udit.chat.ServidorWebSocket
```

En Windows el separador del classpath es `;`. En Linux y macOS es `:`.

Para probarlo sin Flutter, abre `chat/prueba-websocket.html` en el navegador.

### 2. App Flutter

Desde la carpeta `app`, con el servidor local en marcha:

```bash
flutter run -d web-server --web-port 5600
```

Abre `http://localhost:5600` en el navegador. Sin parámetros, la app se conecta a
`ws://localhost:8080`.

### Versión TCP (etapa 1)

Desde la carpeta `chat`, tras compilar como en el paso 1. El servidor TCP usa el
puerto 8082:

```bash
java -cp "target/classes;target/dependency/*" es.udit.chat.ServidorChat
java -cp "target/classes;target/dependency/*" es.udit.chat.ClienteConsola ana
```

Abre varias terminales con `ClienteConsola` y nombres distintos para chatear
entre ellas.

## Pruebas

Desde la carpeta `chat`:

```bash
mvn test
```

Prueban el protocolo, los mensajes, las sesiones y el reparto en las
conversaciones.

## Despliegue en Render

Render construye el servidor con [chat/Dockerfile](chat/Dockerfile), en dos
etapas:

1. Compila con Maven.
2. Lo ejecuta con un JRE pequeño.

`chat/.dockerignore` deja fuera `.env` y `target/`.

| Ajuste en Render | Valor |
| --- | --- |
| Root Directory | `chat` |
| Runtime | Docker |
| Instance | Free |
| Environment | Solo `MONGODB_URI` (Render pone `PORT` por su cuenta) |

Render pone el certificado HTTPS, así que la app se conecta con `wss://` sin
cambiar el código.

En el plan gratuito el servicio se duerme si no se usa, y despertarlo tarda
cerca de un minuto.

## Conectar la app al servidor de Render

La dirección del servidor se elige **al compilar** con `--dart-define`. El
mismo código sirve para local y para la nube.

Probar en el navegador:

```bash
flutter run -d web-server --web-port 5600 --dart-define=SERVIDOR=wss://reto05-chat-demo-urbh.onrender.com
```

Generar el APK para Android:

```bash
flutter build apk --release --dart-define=SERVIDOR=wss://reto05-chat-demo-urbh.onrender.com
```

El APK queda en `app/build/app/outputs/flutter-apk/app-release.apk`. Contiene
solo la dirección pública del servidor, nunca claves.

La versión release necesita el permiso de Internet en
`app/android/app/src/main/AndroidManifest.xml`. Ya está añadido.

## Publicar la landing y el chat web

La landing y la app web se publican juntas en un **segundo** servicio de Render,
de tipo Static Site. El servidor Java sigue en su propio Web Service.

| Ajuste en Render | Valor |
| --- | --- |
| Branch | `main` |
| Root Directory | *(vacío)* |
| Publish Directory | `publico` |

Build Command, en una sola línea:

```bash
git clone --depth 1 -b 3.47.4 https://github.com/flutter/flutter.git /tmp/flutter && (cd app && /tmp/flutter/bin/flutter build web --release --base-href /chat/ --dart-define=SERVIDOR=wss://reto05-chat-demo-urbh.onrender.com) && mkdir -p publico && cp -r landing/. publico/ && cp -r app/build/web publico/chat
```

La landing queda en `/` y la app web en `/chat/`. El APK se descarga desde las
Releases de GitHub: hay que subirlo con el nombre `app-release.apk`, porque el
botón y el código QR apuntan a ese archivo.

## Problemas frecuentes

| Síntoma | Causa probable |
| --- | --- |
| La app no conecta con Render | Usar `https://` en vez de `wss://`, o añadir `:8080` a la URL |
| La primera conexión tarda mucho | El servicio gratuito de Render estaba dormido |
| El APK no conecta pero en el navegador sí | Falta el permiso de Internet en el `AndroidManifest.xml` |
| `flutter run -d chrome` falla con *debug service* | Usa `-d web-server` y abre la URL a mano |
| Abrir la URL de Render en el navegador da 404 | Es normal: el servidor solo responde a WebSocket |
