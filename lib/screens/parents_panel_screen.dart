import 'dart:ui';
import 'package:flutter/material.dart';
import '../services/local_storage_service.dart';

class ParentsPanelScreen extends StatefulWidget {
  const ParentsPanelScreen({super.key});

  @override
  State<ParentsPanelScreen> createState() => _ParentsPanelScreenState();
}

class _ParentsPanelScreenState extends State<ParentsPanelScreen> {
  bool _isAuthenticated = false;
  final TextEditingController _pinController = TextEditingController();
  String _pinError = '';
  List _logs = [];
  bool _isSyncing = false;

  @override
  void initState() {
    super.initState();
    LocalStorageService.ensureDefaultPin();
  }

  Future<void> _verificarPin() async {
    final valido = await LocalStorageService.verifyParentPin(_pinController.text.trim());
    if (valido) {
      await _cargarDatos();
      setState(() {
        _isAuthenticated = true;
        _pinError = '';
      });
    } else {
      setState(() {
        _pinError = 'PIN incorrecto (Por defecto: 1234)';
      });
    }
  }

  Future<void> _cargarDatos() async {
    final data = await LocalStorageService.getLogs();
    if (!mounted) return;
    setState(() {
      _logs = data;
    });
  }

  Future<void> _sincronizarAhora() async {
    setState(() => _isSyncing = true);
    final count = await LocalStorageService.trySyncPending();
    await _cargarDatos();
    if (!mounted) return;
    setState(() => _isSyncing = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          count > 0
              ? 'Sincronizados $count registros con la nube'
              : 'Sin conexión o sin registros pendientes (Modo Offline activo)',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final total = _logs.length;
    final aciertos = _logs.where((e) => e['is_correct'] == 1).length;
    final precision = total == 0 ? 0 : ((aciertos / total) * 100).round();
    final avgMicros = total == 0
        ? 0
        : (_logs.map((e) => e['inference_us'] as int).reduce((a, b) => a + b) / total).round();
    final pendientes = _logs.where((e) => e['synced'] == 0).length;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF4A90E2), Color(0xFF50E3C2)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const Expanded(
                      child: Text(
                        'Panel de Métricas y Edge AI',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    if (_isAuthenticated)
                      IconButton(
                        icon: _isSyncing
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                              )
                            : const Icon(Icons.sync, color: Colors.white),
                        tooltip: 'Sincronizar registros offline',
                        onPressed: _isSyncing ? null : _sincronizarAhora,
                      ),
                  ],
                ),
              ),
              Expanded(
                child: !_isAuthenticated
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: GlassCard(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.lock_outline, color: Colors.white, size: 42),
                                const SizedBox(height: 12),
                                const Text(
                                  'Acceso Parental Seguro (SHA-256)',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                TextField(
                                  controller: _pinController,
                                  obscureText: true,
                                  keyboardType: TextInputType.number,
                                  style: const TextStyle(color: Colors.white, fontSize: 20),
                                  decoration: InputDecoration(
                                    hintText: 'Ingresa PIN (1234)',
                                    hintStyle: const TextStyle(color: Colors.white60),
                                    filled: true,
                                    fillColor: Colors.white.withOpacity(0.15),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide.none,
                                    ),
                                  ),
                                ),
                                if (_pinError.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Text(_pinError, style: const TextStyle(color: Colors.yellowAccent)),
                                ],
                                const SizedBox(height: 16),
                                ElevatedButton(
                                  onPressed: _verificarPin,
                                  child: const Text('Desbloquear Panel'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    : Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Column(
                          children: [
                            GlassCard(
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceAround,
                                children: [
                                  _metricItem('Precisión', '$precision%'),
                                  _metricItem('Latencia AI', '$avgMicros µs'),
                                  _metricItem('Cola Offline', '$pendientes'),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                            Expanded(
                              child: _logs.isEmpty
                                  ? const Center(
                                      child: Text(
                                        'Juega una partida para registrar telemetría Edge AI',
                                        style: TextStyle(color: Colors.white),
                                      ),
                                    )
                                  : ListView.builder(
                                      itemCount: _logs.length,
                                      itemBuilder: (context, index) {
                                        final item = _logs[index];
                                        final synced = item['synced'] == 1;
                                        return Card(
                                          color: Colors.white.withOpacity(0.18),
                                          margin: const EdgeInsets.only(bottom: 8),
                                          child: ListTile(
                                            leading: Icon(
                                              item['is_correct'] == 1
                                                  ? Icons.check_circle
                                                  : Icons.error_outline,
                                              color: item['is_correct'] == 1
                                                  ? Colors.greenAccent
                                                  : Colors.orangeAccent,
                                            ),
                                            title: Text(
                                              item['context_state'],
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            subtitle: Text(
                                              'Inferencia: ${item['inference_us']} µs | Nivel: ${item['difficulty']}',
                                              style: const TextStyle(color: Colors.white70),
                                            ),
                                            trailing: Chip(
                                              label: Text(
                                                synced ? 'Sync' : 'Offline',
                                                style: const TextStyle(fontSize: 11),
                                              ),
                                              backgroundColor: synced
                                                  ? Colors.greenAccent
                                                  : Colors.orangeAccent,
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                            ),
                          ],
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _metricItem(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 13)),
      ],
    );
  }
}

class GlassCard extends StatelessWidget {
  final Widget child;

  const GlassCard({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.2),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withOpacity(0.3)),
          ),
          child: child,
        ),
      ),
    );
  }
}