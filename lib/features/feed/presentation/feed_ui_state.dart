import 'package:flutter/foundation.dart';

class FeedUiState extends ChangeNotifier {
  FeedUiState({required bool initialEvents}) : eventsTab = initialEvents;
  String query = '', category = 'Все';
  bool eventsTab, favoritesOnly = false, oldestFirst = false;
  String eventTag = 'Все';
  void setEventTag(String value) {
    if (eventTag == value) return;
    eventTag = value;
    notifyListeners();
  }

  void toggleSort() {
    oldestFirst = !oldestFirst;
    notifyListeners();
  }

  void setEvents(bool value) {
    if (eventsTab == value) return;
    eventsTab = value;
    notifyListeners();
  }

  void setQuery(String value) {
    final normalized = value.trim().toLowerCase();
    if (query == normalized) return;
    query = normalized;
    notifyListeners();
  }

  void setCategory(String value) {
    if (category == value) return;
    category = value;
    notifyListeners();
  }

  void setFavoritesOnly(bool value) {
    if (favoritesOnly == value) return;
    favoritesOnly = value;
    notifyListeners();
  }
}
