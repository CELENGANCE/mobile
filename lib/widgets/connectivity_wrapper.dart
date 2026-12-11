import 'dart:async';

import 'package:flutter/material.dart';

import '../services/connectivity_service.dart';
import '../Screens/internet_connection_lost_screen.dart';

class ConnectivityWrapper extends StatefulWidget {
  final Widget child;

  const ConnectivityWrapper({super.key, required this.child});

  @override
  State<ConnectivityWrapper> createState() => _ConnectivityWrapperState();
}

class _ConnectivityWrapperState extends State<ConnectivityWrapper> {
  bool _isConnected = true;

  StreamSubscription<bool>? _subscription;

  @override
  void initState() {
    super.initState();

    _subscription = ConnectivityService.instance.connectionStream.listen((
      connected,
    ) {
      if (!mounted) return;

      setState(() {
        _isConnected = connected;
      });
    });

    _checkConnection();
  }

  Future<void> _checkConnection() async {
    final connected = await ConnectivityService.instance.isConnected();

    if (!mounted) return;

    setState(() {
      _isConnected = connected;
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,

        if (!_isConnected)
          Positioned.fill(
            child: InternetConnectionLostScreen(onRetry: _checkConnection),
          ),
      ],
    );
  }
}
