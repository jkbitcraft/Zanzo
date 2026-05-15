import 'package:flutter/material.dart';

class MyNotesScreen extends StatelessWidget {
  const MyNotesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My notes')),
      body: const Center(
        child: Text('My notes — coming soon.'),
      ),
    );
  }
}
