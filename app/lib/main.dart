import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

// Dirección del servidor Java. En el navegador del mismo PC vale localhost.
// En el emulador Android el PC se ve como 10.0.2.2: ws://10.0.2.2:8080
// La dirección se elige AL COMPILAR con --dart-define=SERVIDOR=...
// (por ejemplo wss://udit-chat-demo.onrender.com). Sin ese parámetro se usa
// el servidor local: el mismo código sirve para local y para la nube.
const String servidor = String.fromEnvironment(
  'SERVIDOR',
  defaultValue: 'ws://localhost:8080',
);

// La misma conversación que usa la página prueba-websocket.html.
const String conversacion = 'con-general';

// ======================================================================
// COLORES: todos juntos aquí para cambiar el aspecto en un solo sitio.
// ======================================================================
const Color azulOscuro = Color(0xFF0D47A1); // franja superior de la página
const Color azul = Color(0xFF1E88E5); // botones, avatares, nombres
const Color celestePagina = Color(0xFFDCEBF7); // fondo de la página
const Color celesteChat = Color(0xFFEAF4FC); // fondo detrás de las burbujas
const Color celesteMio = Color(0xFFCFE8FF); // burbujas propias
const Color grisCabecera = Color(0xFFF0F5FA); // barras de arriba y de abajo
const Color textoSecundario = Color(0xFF5F6B7A); // horas, subtítulos

// Por debajo de este ancho (un móvil) la ventana ocupa toda la pantalla.
const double anchoMovil = 700;

void main() {
  runApp(const UditChatApp());
}

/// La app: solo configura el tema y muestra la primera pantalla.
class UditChatApp extends StatelessWidget {
  const UditChatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'UDIT Chat',
      debugShowCheckedModeBanner: false, // quita la etiqueta "DEBUG"
      theme: ThemeData(
        // Material 3 genera la paleta a partir del azul: así todo combina.
        colorSchemeSeed: azul,
        scaffoldBackgroundColor: celestePagina,
      ),
      home: const PantallaNombre(),
    );
  }
}

// ======================================================================
// MARCO COMÚN: franja azul arriba, fondo celeste y una ventana centrada.
// Lo usan las dos pantallas para que la app tenga siempre el mismo aspecto.
// ======================================================================

class _Marco extends StatelessWidget {
  final Widget child;
  final double anchoMaximo;
  final bool ocuparAlto; // true en el chat; false en la entrada (se ajusta al contenido)

  const _Marco({
    required this.child,
    required this.anchoMaximo,
    this.ocuparAlto = false,
  });

  @override
  Widget build(BuildContext context) {
    // LayoutBuilder nos dice cuánto espacio hay, para decidir el diseño.
    return LayoutBuilder(builder: (context, espacio) {
      // En un móvil no tiene sentido dejar márgenes: la ventana es la pantalla.
      if (espacio.maxWidth < anchoMovil) {
        return ColoredBox(
          color: Colors.white,
          child: SafeArea(child: child),
        );
      }

      return Stack(
        children: [
          // Capa de atrás: franja azul oscuro y, debajo, fondo celeste.
          Column(
            children: [
              Container(height: 130, color: azulOscuro),
              const Expanded(child: ColoredBox(color: celestePagina)),
            ],
          ),
          // Capa de delante: la ventana blanca, centrada y con sombra.
          Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints:
                    BoxConstraints(maxWidth: anchoMaximo, maxHeight: 900),
                child: SizedBox(
                  width: double.infinity,
                  height: ocuparAlto ? double.infinity : null,
                  child: Material(
                    color: Colors.white,
                    elevation: 6,
                    borderRadius: BorderRadius.circular(12),
                    // Recorta el contenido a las esquinas redondeadas.
                    clipBehavior: Clip.antiAlias,
                    child: child,
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    });
  }
}

// ======================================================================
// PANTALLA 1: el usuario escribe su nombre
// ======================================================================

class PantallaNombre extends StatefulWidget {
  const PantallaNombre({super.key});

  @override
  State<PantallaNombre> createState() => _PantallaNombreState();
}

class _PantallaNombreState extends State<PantallaNombre> {
  final _nombre = TextEditingController();

  void _entrar() {
    final nombre = _nombre.text.trim();
    if (nombre.isEmpty) return; // el servidor rechazaría un usuarioId vacío
    // Pasamos a la pantalla de chat llevándonos el nombre.
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => PantallaChat(nombre: nombre)),
    );
  }

  @override
  void dispose() {
    _nombre.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;

    return Scaffold(
      body: _Marco(
        anchoMaximo: 440,
        child: SingleChildScrollView(
          // El scroll evita que el teclado del móvil tape el botón.
          padding: const EdgeInsets.all(40),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(
                child: CircleAvatar(
                  radius: 40,
                  backgroundColor: azul,
                  child: Icon(Icons.forum_rounded,
                      size: 40, color: Colors.white),
                ),
              ),
              const SizedBox(height: 20),
              Text('UDIT Chat',
                  textAlign: TextAlign.center,
                  style: textos.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold, color: azulOscuro)),
              const SizedBox(height: 8),
              Text('Escribe tu nombre para entrar en la conversación',
                  textAlign: TextAlign.center,
                  style: textos.bodyMedium?.copyWith(color: textoSecundario)),
              const SizedBox(height: 28),
              TextField(
                controller: _nombre,
                autofocus: true,
                textInputAction: TextInputAction.go,
                decoration: InputDecoration(
                  hintText: 'Tu nombre',
                  prefixIcon: const Icon(Icons.person_outline_rounded),
                  filled: true,
                  fillColor: grisCabecera,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                ),
                onSubmitted: (_) => _entrar(),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _entrar,
                style: FilledButton.styleFrom(
                  backgroundColor: azul,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                child: const Text('Entrar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ======================================================================
// PANTALLA 2: el chat
// ======================================================================

class PantallaChat extends StatefulWidget {
  final String nombre;

  const PantallaChat({super.key, required this.nombre});

  @override
  State<PantallaChat> createState() => _PantallaChatState();
}

class _PantallaChatState extends State<PantallaChat> {
  late final WebSocketChannel _canal; // la conexión con el servidor
  final _texto = TextEditingController();
  // Controla el scroll de la lista: lo usamos para bajar al último mensaje.
  final _scroll = ScrollController();

  // Lo que se pinta en pantalla. Cada mensaje es el Map que manda el servidor
  // (id, conversacionId, emisorId, texto, enviadoEn).
  final List<Map<String, dynamic>> _mensajes = [];
  String? _error;

  /// Se ejecuta UNA vez, al aparecer la pantalla: abrimos la conexión.
  @override
  void initState() {
    super.initState();
    _canal = WebSocketChannel.connect(Uri.parse(servidor));

    // Primer mensaje del protocolo: UNIRSE a la conversación.
    _canal.sink.add(jsonEncode({
      'evento': 'UNIRSE',
      'conversacionId': conversacion,
      'usuarioId': widget.nombre,
    }));

    // Cada vez que llega algo del servidor, se llama a _recibir.
    _canal.stream.listen(
      _recibir,
      onError: (_) => _mostrarError('Error en la conexión'),
      onDone: () => _mostrarError('Conexión cerrada'),
    );
  }

  void _mostrarError(String texto) {
    // "mounted" es false si la pantalla ya se cerró: entonces no hay nada que pintar.
    if (mounted) setState(() => _error ??= texto);
  }

  /// Es el mismo patrón que SesionCliente.procesar, visto desde el otro lado:
  /// miramos el campo "evento" y decidimos qué hacer.
  void _recibir(dynamic linea) {
    final datos = jsonDecode(linea as String) as Map<String, dynamic>;

    // setState avisa a Flutter de que los datos cambiaron: redibuja la lista.
    setState(() {
      switch (datos['evento']) {
        case 'HISTORIAL':
          // Al entrar, los últimos mensajes guardados en MongoDB.
          _mensajes
            ..clear()
            ..addAll((datos['mensajes'] as List).cast<Map<String, dynamic>>());
        case 'MENSAJE':
          // Un mensaje nuevo de cualquier participante (también los nuestros).
          _mensajes.add(datos['mensaje'] as Map<String, dynamic>);
        case 'ERROR':
          _error = '${datos['codigo']}: ${datos['mensaje']}';
      }
    });
    _bajarAlFinal();
  }

  /// Como en cualquier app de chat, al llegar un mensaje se ve el último.
  void _bajarAlFinal() {
    // Esperamos a que Flutter pinte el mensaje nuevo; si no, la lista
    // aún no "sabe" que es más larga y no bajaría hasta el final.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  void _enviar() {
    final texto = _texto.text.trim();
    if (texto.isEmpty) return;
    // Solo mandamos conversación y texto. El emisor, el id y la fecha
    // los pone el SERVIDOR: el cliente no puede falsearlos.
    _canal.sink.add(jsonEncode({
      'evento': 'ENVIAR',
      'conversacionId': conversacion,
      'texto': texto,
    }));
    _texto.clear();
  }

  /// Se ejecuta al salir de la pantalla: cerramos la conexión.
  /// Así el servidor llama a onClose y nos saca de la conversación.
  @override
  void dispose() {
    _canal.sink.close();
    _texto.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _Marco(
        anchoMaximo: 1200,
        ocuparAlto: true,
        child: LayoutBuilder(builder: (context, espacio) {
          // El panel lateral solo cabe en pantallas anchas (un PC).
          final conPanel = espacio.maxWidth >= 900;
          return Row(
            children: [
              if (conPanel) ...[
                SizedBox(
                  width: 320,
                  child: _PanelLateral(
                    nombre: widget.nombre,
                    ultimo: _mensajes.isEmpty ? null : _mensajes.last,
                  ),
                ),
                const VerticalDivider(width: 1),
              ],
              Expanded(child: _zonaChat()),
            ],
          );
        }),
      ),
    );
  }

  /// La parte derecha: cabecera, mensajes y barra para escribir.
  Widget _zonaChat() {
    return Column(
      children: [
        _cabecera(),
        if (_error != null) _AvisoError(texto: _error!),
        Expanded(
          child: ColoredBox(
            color: celesteChat,
            child: _mensajes.isEmpty
                ? const _ChatVacio()
                : LayoutBuilder(builder: (context, espacio) {
                    // Una burbuja nunca ocupa más del 65 % del ancho del chat.
                    final anchoBurbuja = espacio.maxWidth * 0.65;
                    return ListView.builder(
                      controller: _scroll,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 16),
                      itemCount: _mensajes.length,
                      itemBuilder: (_, i) {
                        final m = _mensajes[i];
                        // Si el anterior es de la misma persona no repetimos
                        // su nombre: así los mensajes seguidos se agrupan.
                        final mismoQueAnterior = i > 0 &&
                            _mensajes[i - 1]['emisorId'] == m['emisorId'];
                        return _Burbuja(
                          mensaje: m,
                          esMio: m['emisorId'] == widget.nombre,
                          mostrarNombre: !mismoQueAnterior,
                          anchoMaximo: anchoBurbuja,
                        );
                      },
                    );
                  }),
          ),
        ),
        _barraEscribir(),
      ],
    );
  }

  /// Barra de arriba del chat: avatar, nombre de la conversación y botón de salir.
  Widget _cabecera() {
    return Container(
      height: 64,
      color: grisCabecera,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          const CircleAvatar(
            backgroundColor: azul,
            child: Icon(Icons.groups_rounded, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('General',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                Text('Conectado como ${widget.nombre}',
                    style:
                        const TextStyle(fontSize: 13, color: textoSecundario)),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Salir',
            icon: const Icon(Icons.logout_rounded, color: textoSecundario),
            // Volver a la pantalla del nombre. Al cerrarse esta pantalla,
            // dispose() cierra la conexión con el servidor.
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  /// Barra de abajo: campo de texto blanco y botón de enviar redondo.
  Widget _barraEscribir() {
    return Container(
      color: grisCabecera,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _texto,
              textInputAction: TextInputAction.send,
              decoration: InputDecoration(
                hintText: 'Escribe un mensaje',
                filled: true,
                fillColor: Colors.white,
                isDense: true,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
              ),
              onSubmitted: (_) => _enviar(),
            ),
          ),
          const SizedBox(width: 10),
          IconButton.filled(
            onPressed: _enviar,
            style: IconButton.styleFrom(backgroundColor: azul),
            icon: const Icon(Icons.send_rounded, color: Colors.white),
          ),
        ],
      ),
    );
  }
}

// ======================================================================
// PIEZAS DE LA PANTALLA DE CHAT
// Están separadas solo para que build() se lea mejor: no tienen estado.
// ======================================================================

/// "HH:mm" en la hora del dispositivo. El servidor manda la fecha en UTC
/// (ISO 8601) y toLocal() la pasa a la zona horaria de quien la mira.
String horaLocal(String? enviadoEn) {
  final fecha = DateTime.tryParse(enviadoEn ?? '')?.toLocal();
  if (fecha == null) return '';
  String dosCifras(int n) => n.toString().padLeft(2, '0');
  return '${dosCifras(fecha.hour)}:${dosCifras(fecha.minute)}';
}

/// Panel de la izquierda: quién eres y la conversación con su último mensaje.
/// Solo hay una conversación ("General"), así que siempre está seleccionada.
class _PanelLateral extends StatelessWidget {
  final String nombre;
  final Map<String, dynamic>? ultimo; // null si aún no hay mensajes

  const _PanelLateral({required this.nombre, required this.ultimo});

  @override
  Widget build(BuildContext context) {
    final vistaPrevia = ultimo == null
        ? 'Aún no hay mensajes'
        : '${ultimo!['emisorId']}: ${ultimo!['texto']}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Cabecera con tu avatar (la inicial de tu nombre).
        Container(
          height: 64,
          color: grisCabecera,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: azulOscuro,
                child: Text(nombre[0].toUpperCase(),
                    style: const TextStyle(color: Colors.white)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(nombre,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Text('Conversaciones',
              style: TextStyle(
                  color: azul, fontWeight: FontWeight.w600, fontSize: 13)),
        ),
        // La conversación actual, marcada en celeste.
        Container(
          color: celesteChat,
          child: ListTile(
            leading: const CircleAvatar(
              backgroundColor: azul,
              child: Icon(Icons.groups_rounded, color: Colors.white),
            ),
            title: const Text('General',
                style: TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(vistaPrevia,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: textoSecundario)),
            trailing: Text(horaLocal(ultimo?['enviadoEn']),
                style: const TextStyle(fontSize: 12, color: textoSecundario)),
          ),
        ),
      ],
    );
  }
}

/// Un mensaje con forma de bocadillo: los nuestros a la derecha en celeste,
/// los de los demás a la izquierda en blanco.
class _Burbuja extends StatelessWidget {
  final Map<String, dynamic> mensaje;
  final bool esMio;
  final bool mostrarNombre;
  final double anchoMaximo;

  const _Burbuja({
    required this.mensaje,
    required this.esMio,
    required this.mostrarNombre,
    required this.anchoMaximo,
  });

  @override
  Widget build(BuildContext context) {
    // La esquina de arriba del lado del emisor queda en pico:
    // es el detalle que hace que parezca un bocadillo.
    const redondo = Radius.circular(10);
    const pico = Radius.circular(0);
    final forma = BorderRadius.only(
      topLeft: esMio || !mostrarNombre ? redondo : pico,
      topRight: esMio && mostrarNombre ? pico : redondo,
      bottomLeft: redondo,
      bottomRight: redondo,
    );

    return Align(
      alignment: esMio ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: EdgeInsets.only(top: mostrarNombre ? 10 : 2),
        constraints: BoxConstraints(maxWidth: anchoMaximo),
        padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
        decoration: BoxDecoration(
          color: esMio ? celesteMio : Colors.white,
          borderRadius: forma,
          // Sombra muy suave para que la burbuja "flote" sobre el fondo.
          boxShadow: const [
            BoxShadow(
                color: Color(0x14000000), blurRadius: 2, offset: Offset(0, 1)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // El nombre solo hace falta en los mensajes de los demás.
            if (mostrarNombre && !esMio)
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(mensaje['emisorId'] ?? '',
                    style: const TextStyle(
                        color: azul,
                        fontWeight: FontWeight.w600,
                        fontSize: 13)),
              ),
            // Wrap pone la hora a la derecha del texto si cabe,
            // y debajo si el texto es largo.
            Wrap(
              alignment: WrapAlignment.end,
              crossAxisAlignment: WrapCrossAlignment.end,
              spacing: 8,
              children: [
                Text(mensaje['texto'] ?? '',
                    style: const TextStyle(fontSize: 15)),
                Text(horaLocal(mensaje['enviadoEn']),
                    style:
                        const TextStyle(fontSize: 11, color: textoSecundario)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Lo que se ve cuando aún no hay mensajes, en vez de un hueco vacío.
class _ChatVacio extends StatelessWidget {
  const _ChatVacio();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Text('Aún no hay mensajes. ¡Escribe el primero!',
            style: TextStyle(color: textoSecundario)),
      ),
    );
  }
}

/// Franja de aviso debajo de la cabecera cuando algo falla.
class _AvisoError extends StatelessWidget {
  final String texto;

  const _AvisoError({required this.texto});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: const Color(0xFFFDECEA),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: Color(0xFFC62828)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(texto,
                style: const TextStyle(color: Color(0xFFC62828))),
          ),
        ],
      ),
    );
  }
}
