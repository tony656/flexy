import 'package:flutter/material.dart';
import '../services/api_service.dart';

class DbStatusIndicator extends StatefulWidget {
  final Widget child;
  const DbStatusIndicator({super.key, required this.child});

  @override
  State<DbStatusIndicator> createState() => _DbStatusIndicatorState();
}

class _DbStatusIndicatorState extends State<DbStatusIndicator> {
  bool _connected = false;
  bool _checking = true;

  @override
  void initState() {
    super.initState();
    _checkHealth();
  }

  Future<void> _checkHealth() async {
    try {
      final result = await ApiService.checkHealth().timeout(const Duration(seconds: 10));
      if (mounted) setState(() {
        _connected = result['success'] == true;
        _checking = false;
      });
    } catch (e) {
      if (mounted) setState(() {
        _connected = false;
        _checking = false;
      });
      print('DB health check failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        Positioned(
          top: MediaQuery.of(context).padding.top + 8,
          right: 8,
          child: Tooltip(
            message: _checking ? 'Checking database...' : (_connected ? 'Database connected' : 'Database disconnected'),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: _checking ? Colors.grey : (_connected ? Colors.green : Colors.red),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _checking ? 'Checking' : (_connected ? 'DB Connected' : 'DB Disconnected'),
                    style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
