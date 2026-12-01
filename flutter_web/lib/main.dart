import 'package:flutter/material.dart';
import 'api.dart';

void main() => runApp(const App());

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Appointment Reminders',
        theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
        home: const Shell(),
      );
}

class _Dest {
  final String label;
  final IconData icon;
  const _Dest(this.label, this.icon);
}

// ---------------------------------------------------------------- shell
class Shell extends StatefulWidget {
  final Api Function(String role)? apiFactory;

  const Shell({super.key, this.apiFactory});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  String role = 'student';
  int index = 0;
  late Api api = widget.apiFactory?.call(role) ?? Api(role);

  List<_Dest> get dests => [
        const _Dest('Appointments', Icons.event),
        const _Dest('New', Icons.add_circle_outline),
        if (role == 'staff') const _Dest('Review queue', Icons.rule),
      ];

  Widget get body {
    switch (index) {
      case 1:
        return NewAppointment(api: api, onCreated: () => setState(() => index = 0));
      case 2:
        return AppointmentFeed(
          key: ValueKey('review-$role'),
          title: 'Review queue',
          emptyText: 'Nothing needs review right now.',
          loader: api.reviewQueue,
          action: (ctx, a, reload) => TextButton(
            onPressed: () => resolveDialog(ctx, api, a, reload),
            child: const Text('Resolve'),
          ),
        );
      default:
        return AppointmentFeed(
          key: ValueKey('list-$role'),
          title: 'Appointments',
          emptyText: 'No appointments yet. Create one in the "New" tab.',
          loader: api.list,
          action: (ctx, a, reload) => (a.status == 'scheduled' || a.status == 'retrying')
              ? TextButton(onPressed: () => cancelIt(ctx, api, a, reload), child: const Text('Cancel'))
              : null,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.of(context).size.width >= 700;
    final d = dests;
    final content = Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 800),
        child: Padding(padding: const EdgeInsets.all(16), child: body),
      ),
    );
    return Scaffold(
      appBar: AppBar(
        title: const Text('Appointment Reminders'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: DropdownButton<String>(
              value: role,
              underline: const SizedBox(),
              items: const [
                DropdownMenuItem(value: 'student', child: Text('Student')),
                DropdownMenuItem(value: 'staff', child: Text('Staff')),
              ],
              onChanged: (v) => setState(() {
                role = v!;
                api = widget.apiFactory?.call(role) ?? Api(role);
                if (index >= dests.length) index = 0;
              }),
            ),
          ),
        ],
      ),
      body: wide
          ? Row(children: [
              NavigationRail(
                selectedIndex: index,
                onDestinationSelected: (i) => setState(() => index = i),
                labelType: NavigationRailLabelType.all,
                destinations: [for (final x in d) NavigationRailDestination(icon: Icon(x.icon), label: Text(x.label))],
              ),
              const VerticalDivider(width: 1),
              Expanded(child: content),
            ])
          : content,
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: index,
              onDestinationSelected: (i) => setState(() => index = i),
              destinations: [for (final x in d) NavigationDestination(icon: Icon(x.icon), label: x.label)],
            ),
    );
  }
}

// ---------------------------------------------------------------- helpers
void showMsg(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

String fmt(DateTime d) => d.toLocal().toString().substring(0, 16);

Future<void> cancelIt(BuildContext ctx, Api api, Appointment a, VoidCallback reload) async {
  try {
    await api.cancel(a.id);
    if (ctx.mounted) showMsg(ctx, 'Appointment cancelled.');
  } on ApiException catch (e) {
    if (ctx.mounted) showMsg(ctx, e.message);
  }
  reload();
}

Future<void> resolveDialog(BuildContext ctx, Api api, Appointment a, VoidCallback reload) async {
  final note = TextEditingController();
  final ok = await showDialog<bool>(
    context: ctx,
    builder: (c) => AlertDialog(
      title: const Text('Resolve review item'),
      content: TextField(controller: note, decoration: const InputDecoration(labelText: 'What did you do? (note)')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Close')),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Resolve')),
      ],
    ),
  );
  if (ok != true) return;
  try {
    await api.resolve(a.id, note.text.trim());
    if (ctx.mounted) showMsg(ctx, 'Marked as resolved.');
  } on ApiException catch (e) {
    if (ctx.mounted) showMsg(ctx, e.message);
  }
  reload();
}

// ---------------------------------------------------------------- list with loading / error / empty states
class AppointmentFeed extends StatefulWidget {
  final String title;
  final String emptyText;
  final Future<List<Appointment>> Function() loader;
  final Widget? Function(BuildContext, Appointment, VoidCallback reload) action;
  const AppointmentFeed({
    super.key,
    required this.title,
    required this.emptyText,
    required this.loader,
    required this.action,
  });
  @override
  State<AppointmentFeed> createState() => _AppointmentFeedState();
}

class _AppointmentFeedState extends State<AppointmentFeed> {
  late Future<List<Appointment>> future = widget.loader();
  void reload() => setState(() => future = widget.loader());

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Row(children: [
        Text(widget.title, style: Theme.of(context).textTheme.titleLarge),
        const Spacer(),
        IconButton(tooltip: 'Refresh', onPressed: reload, icon: const Icon(Icons.refresh)),
      ]),
      Expanded(
        child: FutureBuilder<List<Appointment>>(
          future: future,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator()); // loading
            }
            if (snap.hasError) {
              final e = snap.error;
              return Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.error_outline, size: 40),
                  const SizedBox(height: 8),
                  Text(e is ApiException ? e.message : 'Something went wrong.', textAlign: TextAlign.center),
                  const SizedBox(height: 8),
                  FilledButton(onPressed: reload, child: const Text('Try again')),
                ]),
              );
            }
            final items = snap.data!;
            if (items.isEmpty) return Center(child: Text(widget.emptyText)); // empty
            return ListView.builder(
              itemCount: items.length,
              itemBuilder: (context, i) {
                final a = items[i];
                return Card(
                  child: ListTile(
                    title: Text('${a.studentName} - ${a.service}'),
                    subtitle: Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
                      Chip(label: Text(a.status)),
                      Text('Starts ${fmt(a.startsAt)}'),
                      Text('Attempts: ${a.attempts}'),
                      if (a.lastError != null) Text('Last error: ${a.lastError}'),
                    ]),
                    trailing: widget.action(context, a, reload),
                  ),
                );
              },
            );
          },
        ),
      ),
    ]);
  }
}

// ---------------------------------------------------------------- create form with validation
class NewAppointment extends StatefulWidget {
  final Api api;
  final VoidCallback onCreated;
  const NewAppointment({super.key, required this.api, required this.onCreated});
  @override
  State<NewAppointment> createState() => _NewAppointmentState();
}

class _NewAppointmentState extends State<NewAppointment> {
  final formKey = GlobalKey<FormState>();
  final name = TextEditingController();
  String? service;
  String failMode = 'none'; // demo only: lets you trigger the retry / review paths
  DateTime? when;
  bool busy = false;
  String? serverError;

  Future<void> pickWhen() async {
    final d = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (d == null || !mounted) return;
    final t = await showTimePicker(context: context, initialTime: const TimeOfDay(hour: 9, minute: 0));
    if (t == null) return;
    setState(() => when = DateTime(d.year, d.month, d.day, t.hour, t.minute));
  }

  Future<void> submit() async {
    setState(() => serverError = null);
    if (!formKey.currentState!.validate()) return;
    if (when == null || !when!.isAfter(DateTime.now())) {
      setState(() => serverError = 'Choose a future date and time.');
      return;
    }
    setState(() => busy = true);
    try {
      await widget.api.create(name.text.trim(), service!, when!, failMode: failMode);
      if (!mounted) return;
      showMsg(context, 'Appointment created.');
      widget.onCreated();
    } on ApiException catch (e) {
      setState(() => serverError = e.message); // the server is authoritative
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(children: [
      Text('New appointment', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 12),
      Form(
        key: formKey,
        child: Column(children: [
          TextFormField(
            controller: name,
            decoration: const InputDecoration(labelText: 'Student name', border: OutlineInputBorder()),
            validator: (v) {
              final t = (v ?? '').trim();
              if (t.isEmpty) return 'Name is required.';
              if (t.length > 80) return 'Use 80 characters or fewer.';
              return null;
            },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: service,
            decoration: const InputDecoration(labelText: 'Service', border: OutlineInputBorder()),
            items: [for (final s in services) DropdownMenuItem(value: s, child: Text(s))],
            onChanged: (v) => setState(() => service = v),
            validator: (v) => v == null ? 'Please choose a service.' : null,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: failMode,
            decoration: const InputDecoration(labelText: 'Demo: simulated delivery', border: OutlineInputBorder()),
            items: const [
              DropdownMenuItem(value: 'none', child: Text('Normal')),
              DropdownMenuItem(value: 'transient', child: Text('Temporary failure (recovers on retry)')),
              DropdownMenuItem(value: 'permanent', child: Text('Permanent failure (goes to staff)')),
            ],
            onChanged: (v) => setState(() => failMode = v ?? 'none'),
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: Text(when == null ? 'No date and time chosen' : 'Starts ${fmt(when!)}')),
            OutlinedButton.icon(onPressed: pickWhen, icon: const Icon(Icons.schedule), label: const Text('Pick date and time')),
          ]),
          if (serverError != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(serverError!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: busy ? null : submit,
              child: busy
                  ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Create appointment'),
            ),
          ),
        ]),
      ),
    ]);
  }
}
