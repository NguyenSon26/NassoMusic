import 'package:flutter/material.dart';

class GenreModel {
  final String title;
  final String query;
  final IconData icon;
  final LinearGradient gradient;

  const GenreModel({
    required this.title,
    required this.query,
    required this.icon,
    required this.gradient,
  });
}
