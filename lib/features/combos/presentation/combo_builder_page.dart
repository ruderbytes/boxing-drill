import 'package:combo_caller/features/combos/domain/entities/combo.dart';
import 'package:combo_caller/features/combos/domain/entities/punch.dart';
import 'package:combo_caller/features/combos/domain/usecases/add_combo.dart';
import 'package:combo_caller/features/combos/presentation/combo_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Halaman full screen untuk menyusun combo buatan pengguna:
/// info combo, urutan gerakan terpilih, dan panel pemilihan gerakan
/// (Punch / Defense / Footwork).
class ComboBuilderPage extends ConsumerStatefulWidget {
  const ComboBuilderPage({super.key});

  @override
  ConsumerState<ComboBuilderPage> createState() => _ComboBuilderPageState();
}

class _ComboBuilderPageState extends ConsumerState<ComboBuilderPage> {
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _undoStack = <List<Punch>>[];

  Difficulty _difficulty = Difficulty.beginner;
  MovementCategory _category = MovementCategory.punch;
  List<Punch> _sequence = [];

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  void _pushUndo() => _undoStack.add(List.of(_sequence));

  void _addMovement(Punch movement) {
    setState(() {
      _pushUndo();
      _sequence = [..._sequence, movement];
    });
  }

  void _removeAt(int index) {
    setState(() {
      _pushUndo();
      _sequence = [..._sequence]..removeAt(index);
    });
  }

  void _reorder(int oldIndex, int newIndex) {
    setState(() {
      _pushUndo();
      _sequence = [..._sequence];
      if (newIndex > oldIndex) newIndex--;
      _sequence.insert(newIndex, _sequence.removeAt(oldIndex));
    });
  }

  void _undo() {
    if (_undoStack.isEmpty) return;
    setState(() {
      _sequence = _undoStack.removeLast();
    });
  }

  Future<void> _clearAll() async {
    if (_sequence.isEmpty) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus semua gerakan?'),
        content: const Text('Seluruh urutan combo akan dihapus.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Hapus')),
        ],
      ),
    );
    if (confirmed ?? false) {
      setState(() {
        _pushUndo();
        _sequence = [];
      });
    }
  }

  Future<void> _showStepOptions(int index) async {
    final punch = _sequence[index];
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit),
              title: Text('Geser kiri/kanan chip untuk mengubah urutan'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: Text('Hapus ${punch.code} (${punch.name})'),
              onTap: () {
                Navigator.pop(context);
                _removeAt(index);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _preview() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Preview Combo'),
        content: _sequence.isEmpty
            ? const Text('Belum ada gerakan yang dipilih.')
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (i, p) in _sequence.indexed)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Text('${i + 1}. ${p.code} — ${p.name}'),
                    ),
                ],
              ),
        actions: [
          FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Tutup')),
        ],
      ),
    );
  }

  Future<void> _save() async {
    final messenger = ScaffoldMessenger.of(context);
    if (_name.text.trim().isEmpty) {
      messenger.showSnackBar(const SnackBar(content: Text('Nama combo wajib diisi.')));
      return;
    }
    if (_sequence.isEmpty) {
      messenger.showSnackBar(const SnackBar(content: Text('Pilih minimal satu gerakan.')));
      return;
    }
    await ref.read(comboListProvider.notifier).add(
          ComboInput(
            punches: _sequence,
            name: _name.text,
            description: _description.text.isEmpty ? null : _description.text,
            difficulty: _difficulty,
          ),
        );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: CloseButton(onPressed: () => Navigator.of(context).pop()),
        title: const Text('Tambah Combo'),
        actions: [
          IconButton(icon: const Icon(Icons.visibility_outlined), onPressed: _preview),
        ],
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                children: [
                  Text('Informasi Combo', style: theme.textTheme.titleSmall),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _name,
                    decoration: const InputDecoration(
                      labelText: 'Nama Combo',
                      hintText: 'Contoh: Jab Cross Hook',
                      border: OutlineInputBorder(),
                    ),
                    textCapitalization: TextCapitalization.words,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _description,
                    decoration: const InputDecoration(
                      labelText: 'Deskripsi (opsional)',
                      border: OutlineInputBorder(),
                    ),
                    textCapitalization: TextCapitalization.sentences,
                    maxLines: 2,
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<Difficulty>(
                    segments: [
                      for (final d in Difficulty.values)
                        ButtonSegment(value: d, label: Text(d.label)),
                    ],
                    selected: {_difficulty},
                    onSelectionChanged: (set) => setState(() => _difficulty = set.first),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Text('Urutan Combo', style: theme.textTheme.titleSmall),
                      const Spacer(),
                      IconButton(
                        tooltip: 'Undo',
                        onPressed: _undoStack.isEmpty ? null : _undo,
                        icon: const Icon(Icons.undo),
                      ),
                      IconButton(
                        tooltip: 'Hapus semua',
                        onPressed: _sequence.isEmpty ? null : _clearAll,
                        icon: const Icon(Icons.delete_sweep_outlined),
                      ),
                      IconButton(
                        tooltip: 'Preview',
                        onPressed: _preview,
                        icon: const Icon(Icons.play_circle_outline),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  _SequenceView(
                    sequence: _sequence,
                    onReorder: _reorder,
                    onStepTap: _showStepOptions,
                  ),
                  const SizedBox(height: 20),
                  Text('Pilih Gerakan', style: theme.textTheme.titleSmall),
                  const SizedBox(height: 8),
                  SegmentedButton<MovementCategory>(
                    segments: const [
                      ButtonSegment(value: MovementCategory.punch, label: Text('Punch')),
                      ButtonSegment(value: MovementCategory.defense, label: Text('Defense')),
                      ButtonSegment(value: MovementCategory.footwork, label: Text('Footwork')),
                    ],
                    selected: {_category},
                    onSelectionChanged: (set) => setState(() => _category = set.first),
                  ),
                  const SizedBox(height: 12),
                  _MovementGrid(
                    category: _category,
                    onSelected: _addMovement,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: FilledButton.icon(
                onPressed: _save,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 56),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                ),
                icon: const Icon(Icons.check),
                label: const Text('SIMPAN COMBO'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Chip urutan gerakan: nomor, kode besar, nama, bisa disentuh & digeser.
class _SequenceView extends StatelessWidget {
  const _SequenceView({
    required this.sequence,
    required this.onReorder,
    required this.onStepTap,
  });

  final List<Punch> sequence;
  final void Function(int oldIndex, int newIndex) onReorder;
  final void Function(int index) onStepTap;

  @override
  Widget build(BuildContext context) {
    if (sequence.isEmpty) {
      return Container(
        height: 76,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        ),
        child: Text(
          'Belum ada gerakan — ketuk tombol di bawah',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      );
    }
    return SizedBox(
      height: 88,
      child: ReorderableListView.builder(
        scrollDirection: Axis.horizontal,
        buildDefaultDragHandles: true,
        itemCount: sequence.length,
        onReorder: onReorder,
        proxyDecorator: (child, index, animation) => ScaleTransition(
          scale: animation.drive(Tween(begin: 1.0, end: 1.1)),
          child: child,
        ),
        itemBuilder: (context, index) {
          final punch = sequence[index];
          return _SequenceChip(
            key: ValueKey('${punch.code}-$index-${identityHashCode(punch)}'),
            step: index + 1,
            punch: punch,
            onTap: () => onStepTap(index),
          );
        },
      ),
    );
  }
}

class _SequenceChip extends StatelessWidget {
  const _SequenceChip({
    super.key,
    required this.step,
    required this.punch,
    required this.onTap,
  });

  final int step;
  final Punch punch;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: 76,
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '$step',
                style: TextStyle(fontSize: 10, color: scheme.onSurfaceVariant),
              ),
              Text(
                punch.code,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: scheme.primary,
                  height: 1.1,
                ),
              ),
              Text(
                punch.name,
                style: TextStyle(fontSize: 10, color: scheme.onSurfaceVariant),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Grid tombol gerakan untuk satu kategori.
class _MovementGrid extends StatelessWidget {
  const _MovementGrid({required this.category, required this.onSelected});

  final MovementCategory category;
  final ValueChanged<Punch> onSelected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final movements = Punch.byCategory(category);
    return GridView.count(
      crossAxisCount: 4,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.15,
      children: [
        for (final movement in movements)
          Material(
            color: scheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => onSelected(movement),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    movement.code,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: scheme.primary,
                    ),
                  ),
                  Text(
                    movement.name,
                    style: TextStyle(fontSize: 10, color: scheme.onSurfaceVariant),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
