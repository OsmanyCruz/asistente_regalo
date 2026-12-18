import 'dart:js_interop';

@JS('hardRefresh')
external void _hardRefresh();

/// Borra service workers, cachés y almacenamiento, y recarga la página.
void hardRefresh() => _hardRefresh();

bool get canHardRefresh => true;
