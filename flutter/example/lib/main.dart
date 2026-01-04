import 'package:flutter/material.dart';
import 'package:libsignal_client/libsignal_client.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'libsignal Demo',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      home: const MyHomePage(title: 'libsignal Flutter Demo'),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  String _status = 'Not initialized';
  String _version = '';
  String _lastOperation = '';

  @override
  void initState() {
    super.initState();
    _initializeLibsignal();
  }

  void _initializeLibsignal() {
    try {
      SignalClient.initialize();
      final version = SignalClient.getVersion();
      setState(() {
        _status = 'Initialized';
        _version = version;
        _lastOperation = 'Library initialized successfully';
      });
    } catch (e) {
      setState(() {
        _status = 'Error';
        _lastOperation = 'Failed to initialize: $e';
      });
    }
  }

  void _generateRandomBytes() {
    try {
      final bytes = SignalClient.generateRandomBytes(32);
      setState(() {
        _lastOperation = 'Generated ${bytes.length} random bytes: '
            '${bytes.take(8).map((b) => b.toRadixString(16).padLeft(2, "0")).join(" ")}...';
      });
    } catch (e) {
      setState(() {
        _lastOperation = 'Error generating random bytes: $e';
      });
    }
  }

  void _createProtocolAddress() {
    try {
      final address = ProtocolAddress('alice', 1);
      setState(() {
        _lastOperation = 'Created protocol address: $address';
      });
    } catch (e) {
      setState(() {
        _lastOperation = 'Error creating address: $e';
      });
    }
  }

  void _createIdentityKey() {
    try {
      final bytes = List.generate(32, (i) => i);
      final key = IdentityKey.fromList(bytes);
      setState(() {
        _lastOperation = 'Created identity key: ${key.toHexString().substring(0, 32)}...';
      });
    } catch (e) {
      setState(() {
        _lastOperation = 'Error creating identity key: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Text(widget.title),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Status',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text('Library Status: $_status'),
                    if (_version.isNotEmpty) Text('Version: $_version'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Last Operation',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(_lastOperation),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Operations',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              onPressed: _generateRandomBytes,
              icon: const Icon(Icons.shuffle),
              label: const Text('Generate Random Bytes'),
            ),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              onPressed: _createProtocolAddress,
              icon: const Icon(Icons.person),
              label: const Text('Create Protocol Address'),
            ),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              onPressed: _createIdentityKey,
              icon: const Icon(Icons.key),
              label: const Text('Create Identity Key'),
            ),
          ],
        ),
      ),
    );
  }
}
