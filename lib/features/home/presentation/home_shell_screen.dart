import 'package:flutter/material.dart';

class HomeShellScreen extends StatelessWidget {
  const HomeShellScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('TrayDrop')),
      body: const Center(child: Text('TrayDrop')),
    );
  }
}
