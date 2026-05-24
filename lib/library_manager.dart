import 'package:flutter/foundation.dart';

class LibraryManager {
  static final LibraryManager _instance = LibraryManager._internal();

  factory LibraryManager() {
    return _instance;
  }

  LibraryManager._internal();

  final ValueNotifier<List<String>> savedMovies = ValueNotifier<List<String>>(
    [],
  );

  void addMovie(String url) {
    if (!savedMovies.value.contains(url)) {
      savedMovies.value = [...savedMovies.value, url];
    }
  }

  void removeMovie(String url) {
    if (savedMovies.value.contains(url)) {
      savedMovies.value = List.from(savedMovies.value)..remove(url);
    }
  }

  bool isSaved(String url) {
    return savedMovies.value.contains(url);
  }
}
