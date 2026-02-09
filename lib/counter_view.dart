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
      body: Center(
        child: Column(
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
                    onChanged: (value) =>
                        setState(() => _controller.setStep(value.toInt())),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => setState(() => _controller.increment()),
        child: const Icon(Icons.add),
      ),
    );
  }
}
