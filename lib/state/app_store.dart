import 'package:flutter/foundation.dart';

import 'app_event.dart';
import 'app_state.dart';
import 'reducer.dart';

/// Guarda o estado atual e avisa a interface quando ele muda.
final class AppStore extends ChangeNotifier
    implements ValueListenable<AppState> {
  AppStore(this._state);

  AppState _state;

  @override
  AppState get value => _state;

  void dispatch(AppEvent event) {
    final next = reduce(_state, event);
    if (identical(next, _state)) return;
    _state = next;
    notifyListeners();
  }
}
