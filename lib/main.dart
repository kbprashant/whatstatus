import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';
import 'app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // media_kit (libmpv) must be initialised before any Player is created.
  MediaKit.ensureInitialized();

  // Without this, a widget that throws during build can render as an
  // invisible/blank area with no on-screen indication anything went wrong -
  // exactly the symptom that made the preview-screen black-screen bug hard
  // to diagnose from screenshots alone. Now any such failure shows readable
  // text instead.
  ErrorWidget.builder = (FlutterErrorDetails details) {
    return Material(
      color: Colors.black,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            'Render error:\n${details.exception}',
            style: const TextStyle(color: Colors.redAccent, fontSize: 12),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  };

  runApp(const WhatStatusApp());
}
