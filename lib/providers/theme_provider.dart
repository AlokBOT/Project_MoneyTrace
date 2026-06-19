import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Provides the globally selected theme primary color.
/// Defaults to Neon Green.
final themeColorProvider = StateProvider<Color>((ref) => const Color(0xFFB6FF04));
