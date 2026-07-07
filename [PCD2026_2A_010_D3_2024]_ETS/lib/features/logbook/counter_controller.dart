import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CounterController extends ChangeNotifier {
  int _counter = 0;
  int _step = 1;
  List<String> _history = [];
  String _username = "Guest";

  int get value => _counter;
  int get step => _step;
  List<String> get history => List.unmodifiable(_history);

  void setUsername(String username) {
    _username = username;
  }

  Future<void> loadData() async {
    final prefs = await SharedPreferences.getInstance();
    _counter = prefs.getInt('counter_$_username') ?? 0;
    _history = prefs.getStringList('history_$_username') ?? [];
    notifyListeners();
  }

  Future<void> _saveData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('counter_$_username', _counter);
    await prefs.setStringList('history_$_username', _history);
  }

  void _addHistory(String action) {
    DateTime now = DateTime.now();

    if (_history.length >= 50) {
      // Limit history size
      _history.removeAt(0);
    }

    String time =
        "${now.hour}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}";

    // Format: "User [username] [action] pada [time]"
    _history.add('User $_username $action pada $time');
    _saveData();
  }

  void increment() {
    _counter += _step;
    _addHistory('menambah +$_step');
    notifyListeners();
  }

  void decrement() {
    if (_counter - _step < 0) {
      _counter = 0;
    } else {
      _counter -= _step;
    }
    _addHistory('mengurang -$_step');
    notifyListeners();
  }

  void reset() {
    _counter = 0;
    _addHistory('melakukan reset');
    notifyListeners();
  }

  void setStep(int step) {
    if (_step != step) {
      // Optional: Log step change if needed, user didn't explicitly ask but good for consistency
      // _addHistory('mengubah step menjadi $step');
    }
    _step = step;
    notifyListeners();
  }
}
