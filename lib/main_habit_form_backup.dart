import 'package:flutter/material.dart';

void main() => runApp(const MaterialApp(home: HabitForm()));

class HabitForm extends StatefulWidget {
  const HabitForm({super.key});
  @override
  State<HabitForm> createState() => _HabitFormState();
}

class _HabitFormState extends State<HabitForm> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  TimeOfDay? _time;
  bool _remind = true;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null) setState(() => _time = picked);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add Habit')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Habit name',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Please enter a habit name'
                    : null,
              ),
              const SizedBox(height: 16),
              ListTile(
                title: Text(
                  _time == null ? 'Pick reminder time' : _time!.format(context),
                ),
                trailing: const Icon(Icons.access_time),
                onTap: _pickTime,
              ),
              SwitchListTile(
                title: const Text('Daily reminder'),
                value: _remind,
                onChanged: (v) => setState(() => _remind = v),
              ),
              ElevatedButton(
                onPressed: () {
                  if (_formKey.currentState!.validate()) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Saved: ${_nameController.text}')),
                    );
                  }
                },
                child: const Text('Save Habit'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
