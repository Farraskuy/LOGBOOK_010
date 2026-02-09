import 'package:flutter/material.dart';

class CounterController extends ChangeNotifier {
  int _counter = 0;
  int _step = 1;
  final List<String> _history = [];

  int get value => _counter;
  int get step => _step;

  List<String> get history => List.unmodifiable(_history);

  void _addHistory(String action) {
    DateTime now = DateTime.now();

    if (_history.length >= 5) {
      _history.removeAt(0);
    }

    String time =
        "${now.hour}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}";

    _history.add('User melakukan $action pada $time');
  }

  void increment() {
    _counter += _step;
    _addHistory('increment $_step');
  }

  void decrement() {
    if (_counter - _step < 0) {
      _counter = 0;
    } else {
      _counter -= _step;
    }
    _addHistory('decrement $_step');
  }

  void reset() {
    _counter = 0;
    _addHistory('reset');
  }

  void setStep(int step) {
    if (_step != step) {
      _addHistory('setStep $_step');
    }
    _step = step;
  }
}
