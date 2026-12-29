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
  final _inputCtrl = TextEditingController();
  final _channelLogs = <String, List<String>>{'Server': []};
  final _channels = <String>['Server'];
  String _activeChannel = 'Server';

  Socket? _socket;
  StreamSubscription<String>? _sub;
  late String _nick;

  @override
  void initState() {
    super.initState();
    _nick = widget.config.nick;
    final initial = widget.config.channel
        .split(',')
        .map((c) => c.trim())
        .where((c) => c.isNotEmpty);
    for (final ch in initial) {
      _ensureChannel(ch);
    }
    if (_channels.length > 1) _activeChannel = _channels[1];
    _connect();
  }

  void _ensureChannel(String name) {
    if (!_channelLogs.containsKey(name)) {
      _channelLogs[name] = [];
      _channels.add(name);
    }
  }

  void _append(String channel, String text) {
    setState(() {
      _ensureChannel(channel);
      _channelLogs[channel]!.add(text);
    });
  }

  Future<void> _connect() async {
    _append('Server', '* Connecting to ${widget.config.host}:${widget.config.port}...');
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
        _handleLine,
        onError: (e) => _append('Server', '* Error: $e'),
        onDone: () => _append('Server', '* Disconnected'),
      );
    } catch (e) {
      _append('Server', '* Connect error: $e');
    }
  }

  void _handleLine(String line) {
    if (line.startsWith('PING ')) {
      _sendRaw('PONG ${line.substring(5)}');
      return;
    }
    if (line.contains(' 433 ')) {
      _append(_activeChannel, '* Nick $_nick is already in use.');
      return;
    }
    if (line.contains(' 001 ')) {
      for (final ch in _channels.where((c) => c != 'Server')) {
        _sendRaw('JOIN $ch');
      }
      _append('Server', line);
      return;
    }

    final priv = RegExp(r'^:([^!]+)!.* PRIVMSG (\S+) :(.*)$').firstMatch(line);
    if (priv != null) {
      final sender = priv.group(1)!;
      final target = priv.group(2)!;
      final body = priv.group(3)!;
      final bucket = target.startsWith('#') ? target : sender;
      _append(bucket, '<$sender> $body');
      return;
    }

    _append('Server', line);
  }

  void _sendRaw(String line) => _socket?.write('$line\r\n');

  void _sendChat() {
    final text = _inputCtrl.text.trim();
    if (text.isEmpty) return;

    if (text.startsWith('/join ')) {
      final ch = text.substring(6).trim();
      if (ch.isNotEmpty) {
        _ensureChannel(ch);
        _sendRaw('JOIN $ch');
        setState(() => _activeChannel = ch);
      }
    } else if (text.startsWith('/part') && _activeChannel != 'Server') {
      final ch = _activeChannel;
      _sendRaw('PART $ch');
      setState(() {
        _channels.remove(ch);
        _channelLogs.remove(ch);
        _activeChannel = 'Server';
      });
    } else if (_activeChannel != 'Server') {
      _sendRaw('PRIVMSG $_activeChannel :$text');
      _append(_activeChannel, '<$_nick> $text');
    } else {
      _sendRaw(text);
      _append('Server', '>> $text');
    }
    _inputCtrl.clear();
  }

  Future<void> _showJoinDialog() async {
    final ctrl = TextEditingController(text: '#');
    final ch = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Join Group / Channel'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(hintText: '#channel'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, ctrl.text.trim()), child: const Text('Join')),
        ],
      ),
    );
    ctrl.dispose();
    if (ch != null && ch.isNotEmpty && ch != '#') {
      _ensureChannel(ch);
      _sendRaw('JOIN $ch');
      setState(() => _activeChannel = ch);
    }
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
    final logs = _channelLogs[_activeChannel] ?? const [];
    return Scaffold(
      appBar: AppBar(
        title: Text('$_activeChannel ($_nick)'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_comment_outlined),
            tooltip: 'Join channel',
            onPressed: _showJoinDialog,
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 48,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              scrollDirection: Axis.horizontal,
              itemCount: _channels.length,
              separatorBuilder: (_, __) => const SizedBox(width: 6),
              itemBuilder: (_, i) {
                final ch = _channels[i];
                return ChoiceChip(
                  label: Text(ch),
                  selected: ch == _activeChannel,
                  onSelected: (_) => setState(() => _activeChannel = ch),
                );
              },
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(10),
              itemCount: logs.length,
              itemBuilder: (_, i) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text(
                  logs[i],
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
                ),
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
                    decoration: InputDecoration(
                      hintText: _activeChannel == 'Server'
                          ? 'Raw command or /join #channel'
                          : 'Message $_activeChannel...',
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12),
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
