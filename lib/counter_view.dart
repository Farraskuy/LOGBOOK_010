import 'package:flutter/material.dart';
import 'package:logbook_010/counter_controller.dart';

class CounterView extends StatefulWidget {
  const CounterView({super.key});

  @override
  State<CounterView> createState() => _CounterViewState();
}

class _CounterViewState extends State<CounterView> {
  final CounterController _controller = CounterController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Logbook: versi SRP')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
