import 'package:combo_caller/core/widgets/pill_option_selector.dart';
import 'package:combo_caller/features/combos/domain/entities/combo.dart';
import 'package:combo_caller/features/combos/domain/entities/punch.dart';
import 'package:combo_caller/features/combos/domain/usecases/add_combo.dart';
import 'package:combo_caller/features/combos/presentation/combo_providers.dart';
import 'package:combo_caller/features/drill/domain/entities/voice_cue.dart';
import 'package:combo_caller/features/settings/domain/entities/drill_settings.dart';
import 'package:combo_caller/features/settings/presentation/settings_providers.dart';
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
  final _sequenceScrollController = ScrollController();
  final _undoStack = <List<Punch>>[];

  Difficulty _difficulty = Difficulty.beginner;
  MovementCategory _category = MovementCategory.punch;
  List<Punch> _sequence = [];

  @override
  void dispose() {
    _name.dispose();
    _sequenceScrollController.dispose();
    super.dispose();
  }

  void _pushUndo() => _undoStack.add(List.of(_sequence));

  void _addMovement(Punch movement) {
    setState(() {
      _pushUndo();
      _sequence = [..._sequence, movement];
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_sequenceScrollController.hasClients) {
        _sequenceScrollController.animateTo(
          _sequenceScrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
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

  Future<void> _clearAll(VoiceLanguage lang) async {
    if (_sequence.isEmpty) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr(lang, en: 'Clear all movements?', id: 'Hapus semua gerakan?', es: '¿Vaciar todos los movimientos?', ja: 'すべての動作をクリアしますか？', fr: 'Effacer tous les mouvements ?')),
        content: Text(
          tr(lang, en: 'The entire combo sequence will be cleared.', id: 'Seluruh urutan combo akan dihapus.', es: 'Se borrará toda la secuencia.', ja: 'コンボの全シーケンスがクリアされます。', fr: 'Toute la séquence de combo sera effacée.'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr(lang, en: 'Cancel', id: 'Batal', es: 'Cancelar', ja: 'キャンセル', fr: 'Annuler')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr(lang, en: 'Clear', id: 'Hapus', es: 'Vaciar', ja: 'クリア', fr: 'Effacer')),
          ),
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

  Future<void> _showStepOptions(int index, VoiceLanguage lang) async {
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
              title: Text(
                tr(lang, en: 'Drag left/right on chip to reorder', id: 'Geser kiri/kanan chip untuk mengubah urutan', es: 'Arrastra el chip para reordenar', ja: 'チップを左右にドラッグして並べ替え', fr: 'Faites glisser pour réordonner'),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: Text(
                tr(lang, en: 'Remove ${punch.code} (${punch.name})', id: 'Hapus ${punch.code} (${punch.name})', es: 'Eliminar ${punch.code} (${punch.name})', ja: '${punch.code} (${punch.name}) を削除', fr: 'Supprimer ${punch.code} (${punch.name})'),
              ),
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

  void _preview(VoiceLanguage lang) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr(lang, en: 'Combo Preview', id: 'Preview Combo', es: 'Vista Previa de Combo', ja: 'コンボのプレビュー', fr: 'Aperçu du Combo')),
        content: _sequence.isEmpty
            ? Text(tr(lang, en: 'No movements selected yet.', id: 'Belum ada gerakan yang dipilih.', es: 'Sin movimientos seleccionados.', ja: '動作が選択されていません。', fr: 'Aucun mouvement sélectionné.'))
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
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr(lang, en: 'Close', id: 'Tutup', es: 'Cerrar', ja: '閉じる', fr: 'Fermer')),
          ),
        ],
      ),
    );
  }

  Future<void> _save(VoiceLanguage lang) async {
    final messenger = ScaffoldMessenger.of(context);
    if (_name.text.trim().isEmpty) {
      messenger.showSnackBar(
        SnackBar(content: Text(tr(lang, en: 'Combo name is required.', id: 'Nama combo wajib diisi.', es: 'Nombre de combo requerido.', ja: 'コンボ名が必要です。', fr: 'Le nom du combo est requis.'))),
      );
      return;
    }
    if (_sequence.isEmpty) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            tr(lang, en: 'Select at least one movement.', id: 'Pilih minimal satu gerakan.', es: 'Selecciona al menos un movimiento.', ja: '動作を1つ以上選択してください。', fr: 'Sélectionnez au moins un mouvement.'),
          ),
        ),
      );
      return;
    }
    await ref.read(comboListProvider.notifier).add(
          ComboInput(
            punches: _sequence,
            name: _name.text,
            difficulty: _difficulty,
          ),
        );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lang = ref.watch(settingsProvider).value?.voiceLanguage ?? VoiceLanguage.english;

    return Scaffold(
      appBar: AppBar(
        leading: CloseButton(onPressed: () => Navigator.of(context).pop()),
        title: Text(tr(lang, en: 'Add Combo', id: 'Tambah Combo', es: 'Añadir Combo', ja: 'コンボを追加', fr: 'Ajouter un Combo')),
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                children: [
                  Text(tr(lang, en: 'Combo Info', id: 'Informasi Combo', es: 'Información de Combo', ja: 'コンボ情報', fr: 'Informations du Combo'), style: theme.textTheme.titleSmall),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _name,
                    decoration: InputDecoration(
                      labelText: tr(lang, en: 'Combo Name', id: 'Nama Combo', es: 'Nombre de Combo', ja: 'コンボ名', fr: 'Nom du Combo'),
                      hintText: tr(lang, en: 'e.g. Jab Cross Hook', id: 'Contoh: Jab Cross Hook', es: 'ej. Jab Cross Hook', ja: '例: ジャブ ストレート フック', fr: 'ex. Jab Cross Hook'),
                      border: const OutlineInputBorder(),
                    ),
                    textCapitalization: TextCapitalization.words,
                  ),
                  const SizedBox(height: 12),
                  PillOptionSelector<Difficulty>(
                    options: Difficulty.values,
                    selected: _difficulty,
                    onChanged: (d) => setState(() => _difficulty = d),
                    labelBuilder: (d) => d.labelFor(lang),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Text(tr(lang, en: 'Combo Sequence', id: 'Urutan Combo', es: 'Secuencia de Combo', ja: 'コンボシーケンス', fr: 'Séquence du Combo'), style: theme.textTheme.titleSmall),
                      const Spacer(),
                      IconButton(
                        tooltip: 'Undo',
                        onPressed: _undoStack.isEmpty ? null : _undo,
                        icon: const Icon(Icons.undo),
                      ),
                      IconButton(
                        tooltip: tr(lang, en: 'Clear all', id: 'Hapus semua', es: 'Vaciar todo', ja: 'すべてクリア', fr: 'Tout effacer'),
                        onPressed: _sequence.isEmpty ? null : () => _clearAll(lang),
                        icon: const Icon(Icons.delete_sweep_outlined),
                      ),
                      IconButton(
                        tooltip: 'Preview',
                        onPressed: () => _preview(lang),
                        icon: const Icon(Icons.play_circle_outline),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  _SequenceView(
                    sequence: _sequence,
                    language: lang,
                    scrollController: _sequenceScrollController,
                    onReorder: _reorder,
                    onStepTap: (idx) => _showStepOptions(idx, lang),
                  ),
                  const SizedBox(height: 20),
                  Text(tr(lang, en: 'Select Movement', id: 'Pilih Gerakan', es: 'Seleccionar Movimiento', ja: '動作を選択', fr: 'Sélectionner le Mouvement'), style: theme.textTheme.titleSmall),
                  const SizedBox(height: 8),
                  PillOptionSelector<MovementCategory>(
                    options: MovementCategory.values,
                    selected: _category,
                    onChanged: (cat) => setState(() => _category = cat),
                    labelBuilder: (cat) => switch (cat) {
                      MovementCategory.punch => tr(lang, en: 'Punch', id: 'Pukulan', es: 'Golpe', ja: 'パンチ', fr: 'Coup'),
                      MovementCategory.defense => tr(lang, en: 'Defense', id: 'Bela Diri', es: 'Defensa', ja: 'ディフェンス', fr: 'Défense'),
                      MovementCategory.footwork => tr(lang, en: 'Footwork', id: 'Olah Kaki', es: 'Juego de pies', ja: 'フットワーク', fr: 'Jeu de jambes'),
                    },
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
                onPressed: () => _save(lang),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 56),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                ),
                icon: const Icon(Icons.check),
                label: Text(tr(lang, en: 'SAVE COMBO', id: 'SIMPAN COMBO', es: 'GUARDAR COMBO', ja: 'コンボを保存', fr: 'ENREGISTRER LE COMBO')),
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
    required this.language,
    required this.scrollController,
    required this.onReorder,
    required this.onStepTap,
  });

  final List<Punch> sequence;
  final VoiceLanguage language;
  final ScrollController scrollController;
  final void Function(int oldIndex, int newIndex) onReorder;
  final void Function(int index) onStepTap;

  @override
  Widget build(BuildContext context) {
    if (sequence.isEmpty) {
      return Container(
        height: 76,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Theme.of(context).colorScheme.outlineVariant,
            style: BorderStyle.solid,
          ),
        ),
        child: Text(
          tr(language, en: 'Tap movements below to build combo', id: 'Ketuk gerakan di bawah untuk menyusun combo', es: 'Toca los movimientos abajo para crear un combo', ja: '下の動作をタップしてコンボを作成', fr: 'Appuyez sur les mouvements ci-dessous pour créer un combo'),
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontSize: 13,
          ),
        ),
      );
    }

    return SizedBox(
      height: 76,
      child: ReorderableListView.builder(
        scrollDirection: Axis.horizontal,
        scrollController: scrollController,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        itemCount: sequence.length,
        onReorder: onReorder,
        itemBuilder: (context, index) {
          final p = sequence[index];
          return Container(
            key: ValueKey('step_$index'),
            margin: const EdgeInsets.only(right: 8),
            child: Material(
              color: Theme.of(context).colorScheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                onTap: () => onStepTap(index),
                borderRadius: BorderRadius.circular(16),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 22,
                        height: 22,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primary,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          '${index + 1}',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.onPrimary,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.code,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.primary,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            VoiceCue.of(p, Stance.orthodox).textFor(language),
                            style: const TextStyle(fontSize: 11),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Panel grid pemilihan gerakan: tombol-tombol bulat berisi ikon & nama gerakan.
class _MovementGrid extends StatelessWidget {
  const _MovementGrid({
    required this.category,
    required this.onSelected,
  });

  final MovementCategory category;
  final ValueChanged<Punch> onSelected;

  @override
  Widget build(BuildContext context) {
    final items = Punch.byCategory(category);
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 2.2,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final punch = items[index];
        return FilledButton.tonal(
          onPressed: () => onSelected(punch),
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                punch.code,
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
              ),
              Text(
                punch.name,
                style: const TextStyle(fontSize: 10),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        );
      },
    );
  }
}
