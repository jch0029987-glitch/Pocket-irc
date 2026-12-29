import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:material_ui/material_ui.dart';

void main() => runApp(const IrcClientApp());

class IrcClientApp extends StatelessWidget {
  const IrcClientApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pocket IRC',
      theme: ThemeData.dark(useMaterial3: true),
      home: const ConnectScreen(),
    );
  }
}

class IrcConfig {
  final String host;
  final int port;
  final bool useTls;
  final bool allowBadCert;
  final String serverPassword;
  final String nick;
  final String channel;

  const IrcConfig({
    required this.host,
    required this.port,
    required this.useTls,
    required this.allowBadCert,
    required this.serverPassword,
    required this.nick,
    required this.channel,
  });
}

class ConnectScreen extends StatefulWidget {
  const ConnectScreen({super.key});

  @override
  State<ConnectScreen> createState() => _ConnectScreenState();
}

class _ConnectScreenState extends State<ConnectScreen> {
  final _formKey = GlobalKey<FormState>();
  final _hostCtrl = TextEditingController(text: '127.0.0.1');
  final _portCtrl = TextEditingController(text: '6667');
  final _nickCtrl = TextEditingController(text: 'user1');
  final _channelCtrl = TextEditingController(text: '#general');
  final _passCtrl = TextEditingController();

  bool _useTls = false;
  bool _allowBadCert = false;
  bool _showAdvanced = false;

  void _applyPreset(String host, int port, bool tls, String channel) {
    setState(() {
      _hostCtrl.text = host;
      _portCtrl.text = '$port';
      _useTls = tls;
      _channelCtrl.text = channel;
    });
  }

  void _connect() {
    if (!_formKey.currentState!.validate()) return;

    final config = IrcConfig(
      host: _hostCtrl.text.trim(),
      port: int.tryParse(_portCtrl.text.trim()) ?? (_useTls ? 6697 : 6667),
      useTls: _useTls,
      allowBadCert: _allowBadCert,
      serverPassword: _passCtrl.text,
      nick: _nickCtrl.text.trim(),
      channel: _channelCtrl.text.trim(),
    );

    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => IrcChatScreen(config: config)),
    );
  }

  @override
  void dispose() {
    _hostCtrl.dispose();
    _portCtrl.dispose();
    _nickCtrl.dispose();
    _channelCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Connect to IRC')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text('Quick Presets', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ActionChip(
                  label: const Text('Local (Termux)'),
                  onPressed: () => _applyPreset('127.0.0.1', 6667, false, '#general'),
                ),
                ActionChip(
                  label: const Text('Libera.Chat'),
                  onPressed: () => _applyPreset('irc.libera.chat', 6697, true, '#flutter'),
                ),
                ActionChip(
                  label: const Text('OFTC'),
                  onPressed: () => _applyPreset('irc.oftc.net', 6697, true, '#debian'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _hostCtrl,
              decoration: const InputDecoration(
                labelText: 'Server Host',
                hintText: '127.0.0.1 or irc.libera.chat',
                border: OutlineInputBorder(),
              ),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _portCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Port',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) {
                      final p = int.tryParse(v?.trim() ?? '');
                      if (p == null || p < 1 || p > 65535) return '1-65535';
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                FilterChip(
                  label: const Text('TLS / SSL'),
                  selected: _useTls,
                  onSelected: (val) {
                    setState(() {
                      _useTls = val;
                      if (val && _portCtrl.text == '6667') _portCtrl.text = '6697';
                      if (!val && _portCtrl.text == '6697') _portCtrl.text = '6667';
                    });
                  },
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _nickCtrl,
              decoration: const InputDecoration(
                labelText: 'Nickname',
                border: OutlineInputBorder(),
              ),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _channelCtrl,
              decoration: const InputDecoration(
                labelText: 'Channel(s)',
                hintText: '#general, #dev',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Advanced Options'),
              value: _showAdvanced,
              onChanged: (v) => setState(() => _showAdvanced = v),
            ),
            if (_showAdvanced) ...[
              TextFormField(
                controller: _passCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Server Password (optional PASS)',
                  border: OutlineInputBorder(),
                ),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Allow self-signed TLS cert'),
                subtitle: const Text('Useful for private ngIRCd / homelab servers'),
                value: _allowBadCert,
                onChanged: (v) => setState(() => _allowBadCert = v ?? false),
              ),
            ],
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _connect,
              icon: const Icon(Icons.login),
              label: const Text('Connect'),
            ),
          ],
        ),
      ),
    );
  }
}

class IrcChatScreen extends StatefulWidget {
  final IrcConfig config;
  const IrcChatScreen({super.key, required this.config});

  @override
  State<IrcChatScreen> createState() => _IrcChatScreenState();
}

class _IrcChatScreenState extends State<IrcChatScreen> {
  final _messages = <String>[];
  final _inputCtrl = TextEditingController();
  Socket? _socket;
  StreamSubscription<String>? _sub;
  late String _nick;
  late List<String> _channels;

  @override
  void initState() {
    super.initState();
    _nick = widget.config.nick;
    _channels = widget.config.channel
        .split(',')
        .map((c) => c.trim())
        .where((c) => c.isNotEmpty)
        .toList();
    _connect();
  }

  Future<void> _connect() async {
    setState(() => _messages.add('* Connecting to ${widget.config.host}:${widget.config.port}...'));
    try {
      final socket = widget.config.useTls
          ? await SecureSocket.connect(
              widget.config.host,
              widget.config.port,
              timeout: const Duration(seconds: 10),
              onBadCertificate: widget.config.allowBadCert ? (_) => true : null,
            )
          : await Socket.connect(
              widget.config.host,
              widget.config.port,
              timeout: const Duration(seconds: 10),
            );

      _socket = socket;
      if (widget.config.serverPassword.isNotEmpty) {
        _sendRaw('PASS ${widget.config.serverPassword}');
      }
      _sendRaw('NICK $_nick');
      _sendRaw('USER $_nick 0 * :Pocket IRC');

      _sub = utf8.decoder
          .bind(socket)
          .transform(const LineSplitter())
          .listen(
        (line) {
          if (line.startsWith('PING ')) {
            _sendRaw('PONG ${line.substring(5)}');
            return;
          }
          if (line.contains(' 433 ')) {
            final base = _nick.length > 7 ? _nick.substring(0, 7) : _nick;
            _nick = '${base}_${DateTime.now().second % 10}';
            _sendRaw('NICK $_nick');
            setState(() => _messages.add('* Nick in use, retrying as $_nick'));
            return;
          }
          if (line.contains(' 001 ')) {
            for (final ch in _channels) {
              _sendRaw('JOIN $ch');
            }
          }
          setState(() => _messages.add(line));
        },
        onError: (e) => setState(() => _messages.add('* Error: $e')),
        onDone: () => setState(() => _messages.add('* Disconnected')),
      );
    } catch (e) {
      setState(() => _messages.add('* Connect error: $e'));
    }
  }

  void _sendRaw(String line) => _socket?.write('$line\r\n');

  void _sendChat() {
    final text = _inputCtrl.text.trim();
    if (text.isEmpty || _channels.isEmpty) return;
    final target = _channels.first;
    _sendRaw('PRIVMSG $target :$text');
    setState(() => _messages.add('$_nick: $text'));
    _inputCtrl.clear();
  }

  @override
  void dispose() {
    _sendRaw('QUIT :Leaving');
    _sub?.cancel();
    _socket?.destroy();
    _inputCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final target = _channels.isNotEmpty ? _channels.first : widget.config.host;
    return Scaffold(
      appBar: AppBar(title: Text('$target ($_nick)')),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(8),
              itemCount: _messages.length,
              itemBuilder: (_, i) => Text(
                _messages[i],
                style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
              ),
            ),
          ),
          SafeArea(
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _inputCtrl,
                    onSubmitted: (_) => _sendChat(),
                    decoration: const InputDecoration(
                      hintText: 'Message...',
                      contentPadding: EdgeInsets.symmetric(horizontal: 12),
                    ),
                  ),
                ),
                IconButton(onPressed: _sendChat, icon: const Icon(Icons.send)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
