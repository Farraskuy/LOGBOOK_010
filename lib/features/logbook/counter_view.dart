import 'package:flutter/material.dart';
import 'package:logbook_010/features/auth/login_view.dart';
import 'package:logbook_010/features/logbook/counter_controller.dart';

class CounterView extends StatefulWidget {
  const CounterView({super.key, required this.username});

  final String username;

  @override
  State<CounterView> createState() => _CounterViewState();
}

class _CounterViewState extends State<CounterView> {
  final CounterController _controller = CounterController();

  @override
  void initState() {
    super.initState();
    _controller.addListener(_update);
    _controller.setUsername(widget.username);
    _controller.loadData();
  }

  @override
  void dispose() {
    _controller.removeListener(_update);
    super.dispose();
  }

  void _update() {
    setState(() {});
  }

  void _handleLogout() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Apakah anda yakin ingin logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context); // Close dialog
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (context) => const LoginView()),
                (route) => false,
              );
            },
            child: const Text('Ya', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Logbook: versi SRP'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _handleLogout,
            tooltip: 'Logout',
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Selamat datang, ${widget.username}'),
            const Text('Total hitungan: '),

            Text('${_controller.value}', style: const TextStyle(fontSize: 40)),

            Row(
              children: [
                Text('Step: ${_controller.step}'),
                Expanded(
                  child: Slider(
                    min: 1,
                    max: 5,
                    value: _controller.step.toDouble(),
                    onChanged: (value) => {
                      setState(() => _controller.setStep(value.toInt())),
                    },
                  ),
                ),
              ],
            ),

            Row(
              spacing: 5,
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => setState(() => _controller.increment()),
                    child: Text('Tambah'),
                    style: ElevatedButton.styleFrom(
                      shadowColor: Colors.transparent,
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
                ElevatedButton(
                  onPressed: () => setState(() => _controller.decrement()),
                  child: Text('Kurang'),
                  style: ElevatedButton.styleFrom(
                    shadowColor: Colors.transparent,
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                  ),
                ),
                ElevatedButton(
                  onPressed: () => setState(() => _controller.reset()),
                  child: Text('Reset'),
                  style: ElevatedButton.styleFrom(
                    shadowColor: Colors.transparent,
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),

            Divider(),

            Expanded(
              child: ListView.builder(
                itemCount: _controller.history.length,
                itemBuilder: (context, index) {
                  return ListTile(title: Text(_controller.history[index]));
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
