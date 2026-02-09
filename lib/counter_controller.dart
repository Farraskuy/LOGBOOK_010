class CounterController {
  int _counter = 0;
  int _step = 1;

  List<String> _history = [];

  int get value => _counter;
  int get step => _step;

  List<String> get history => _history;

  void addHistory(String action) {
    DateTime now = DateTime.now();
    if (_history.length > 5) {
      _history.removeAt(0);
    }
    _history.add(
      'User telah melakukan $action, pada tanggal ${now.hour}:${now.minute}:${now.second}',
    );
  }

  void increment() {
    _counter += _step;
    addHistory('increment $_step');
  }

  void dicrement() {
    _counter -= _step;
    addHistory('decrement $_step');
  }

  void reset() {
    _counter = 0;
    addHistory('reset');
  }

  void setStep(int step) {
    _step = step;
    addHistory('setStep $_step');
  }
}
