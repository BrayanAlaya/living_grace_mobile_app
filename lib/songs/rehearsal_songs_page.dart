import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/network/json_api.dart';
import '../core/theme/app_colors.dart';
import '../presentation/widgets/feature_page.dart';
import '../rehearsals/rehearsal_widgets.dart';
import 'song.dart';
import 'song_api.dart';

class RehearsalSongsPage extends StatefulWidget {
  const RehearsalSongsPage({
    super.key,
    required this.api,
    required this.rehearsalId,
    required this.rehearsalName,
    this.canManage = false,
  });

  final SongApi api;
  final int rehearsalId;
  final String rehearsalName;
  final bool canManage;

  @override
  State<RehearsalSongsPage> createState() => _RehearsalSongsPageState();
}

class _RehearsalSongsPageState extends State<RehearsalSongsPage> {
  List<AssignedSong> _songs = const [];
  bool _loading = true;
  bool _busy = false;
  String? _error;
  int? _expandedId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = _songs.isEmpty;
      _error = null;
    });
    try {
      final songs = await widget.api.fetchRehearsalSongs(widget.rehearsalId);
      if (!mounted) return;
      songs.sort((a, b) => a.position.compareTo(b.position));
      setState(() {
        _songs = songs;
        _loading = false;
      });
    } on ApiCallException catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = _songs.isEmpty ? error.message : null;
      });
      if (_songs.isNotEmpty) _snack(error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = _songs.isEmpty ? 'No se pudo cargar el repertorio.' : null;
      });
    }
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _move(int index, int delta) async {
    final next = index + delta;
    if (_busy || next < 0 || next >= _songs.length) return;
    final ordered = [..._songs];
    final item = ordered.removeAt(index);
    ordered.insert(next, item);
    setState(() => _busy = true);
    try {
      final songs = await widget.api.reorderSongs(
        widget.rehearsalId,
        [for (final song in ordered) song.songId],
      );
      if (!mounted) return;
      songs.sort((a, b) => a.position.compareTo(b.position));
      setState(() {
        _songs = songs;
        _busy = false;
      });
    } on ApiCallException catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      _snack(error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      _snack('No se pudo cambiar el orden.');
    }
  }

  Future<void> _remove(AssignedSong song) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.api.removeFromRehearsal(widget.rehearsalId, song.songId);
      if (!mounted) return;
      setState(() => _busy = false);
      await _load();
    } on ApiCallException catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      _snack(error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      _snack('No se pudo quitar la canción.');
    }
  }

  Future<void> _add() async {
    final selected = await showModalBottomSheet<Song>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) {
        return _SongPicker(
          api: widget.api,
          assignedIds: {for (final song in _songs) song.songId},
        );
      },
    );
    if (selected == null || !mounted) return;
    final position = _songs.isEmpty
        ? 1
        : _songs.map((song) => song.position).reduce((a, b) => a > b ? a : b) +
              1;
    setState(() => _busy = true);
    try {
      final songs = await widget.api.assignSongs(widget.rehearsalId, [
        (songId: selected.id, position: position),
      ]);
      if (!mounted) return;
      songs.sort((a, b) => a.position.compareTo(b.position));
      setState(() {
        _songs = songs;
        _busy = false;
      });
    } on ApiCallException catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      _snack(error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      _snack('No se pudo asignar la canción.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return FeaturePage(
      title: 'Repertorio',
      onBack: () => Navigator.of(context).pop(),
      headerAction: widget.canManage
          ? CircleIconButton(
              icon: Icons.add,
              onPressed: _busy ? () {} : _add,
            )
          : null,
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? FeatureMessage(text: _error!, action: 'Reintentar', onAction: _load)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: Text(
                    widget.rehearsalName,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.label),
                  ),
                ),
                Expanded(
                  child: _songs.isEmpty
                      ? const FeatureMessage(
                          text: 'Este ensayo todavía no tiene canciones.',
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                          itemCount: _songs.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final song = _songs[index];
                            final expanded = _expandedId == song.songId;
                            return RoundedCard(
                              onTap: () {
                                setState(() {
                                  _expandedId = expanded ? null : song.songId;
                                });
                              },
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 16,
                                        backgroundColor: AppColors.black,
                                        child: Text(
                                          '${song.position}',
                                          style: const TextStyle(
                                            color: AppColors.white,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              song.title,
                                              style: const TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                            if (song.artist != null ||
                                                song.musicalKey != null)
                                              Text(
                                                [
                                                  if (song.artist != null)
                                                    song.artist!,
                                                  if (song.musicalKey != null)
                                                    song.musicalKey!,
                                                ].join(' · '),
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  color: AppColors.label,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (expanded) ...[
                                    const SizedBox(height: 12),
                                    Text(
                                      song.lyrics ?? 'Sin letra.',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        height: 1.4,
                                      ),
                                    ),
                                    if (song.referenceUrl != null) ...[
                                      const SizedBox(height: 8),
                                      SelectableText(
                                        song.referenceUrl!,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          color: AppColors.link,
                                        ),
                                      ),
                                      TextButton.icon(
                                        onPressed: () async {
                                          await Clipboard.setData(
                                            ClipboardData(
                                              text: song.referenceUrl!,
                                            ),
                                          );
                                          if (!context.mounted) return;
                                          _snack('Enlace copiado.');
                                        },
                                        icon: const Icon(
                                          Icons.copy_rounded,
                                          size: 16,
                                        ),
                                        label: const Text('Copiar enlace'),
                                      ),
                                    ],
                                  ],
                                  if (widget.canManage) ...[
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        IconButton(
                                          tooltip: 'Subir',
                                          onPressed: _busy || index == 0
                                              ? null
                                              : () => _move(index, -1),
                                          icon: const Icon(
                                            Icons.arrow_upward_rounded,
                                          ),
                                        ),
                                        IconButton(
                                          tooltip: 'Bajar',
                                          onPressed:
                                              _busy || index == _songs.length - 1
                                              ? null
                                              : () => _move(index, 1),
                                          icon: const Icon(
                                            Icons.arrow_downward_rounded,
                                          ),
                                        ),
                                        const Spacer(),
                                        IconButton(
                                          tooltip: 'Quitar',
                                          onPressed: _busy
                                              ? null
                                              : () => _remove(song),
                                          icon: const Icon(
                                            Icons.delete_outline,
                                            color: AppColors.error,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}

class _SongPicker extends StatefulWidget {
  const _SongPicker({required this.api, required this.assignedIds});

  final SongApi api;
  final Set<int> assignedIds;

  @override
  State<_SongPicker> createState() => _SongPickerState();
}

class _SongPickerState extends State<_SongPicker> {
  final _controller = TextEditingController();
  List<Song> _songs = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _search('');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _search(String value) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await widget.api.fetchPage(limit: 20, search: value);
      if (!mounted) return;
      setState(() {
        _songs = page.items;
        _loading = false;
      });
    } on ApiCallException catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'No se pudo buscar en el catálogo.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 16 + bottom),
      child: SizedBox(
        height: 420,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Agregar canción',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              onSubmitted: _search,
              decoration: InputDecoration(
                hintText: 'Buscar por título o artista',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: AppColors.inputFill,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(28),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                  ? FeatureMessage(
                      text: _error!,
                      action: 'Reintentar',
                      onAction: () => _search(_controller.text),
                    )
                  : _songs.isEmpty
                  ? const FeatureMessage(text: 'No hay canciones para mostrar.')
                  : ListView.separated(
                      itemCount: _songs.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final song = _songs[index];
                        final assigned = widget.assignedIds.contains(song.id);
                        return ListTile(
                          title: Text(song.title),
                          subtitle: song.subtitle.isEmpty
                              ? null
                              : Text(song.subtitle),
                          enabled: !assigned,
                          trailing: assigned
                              ? const Text(
                                  'Asignada',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.label,
                                  ),
                                )
                              : null,
                          onTap: assigned
                              ? null
                              : () => Navigator.of(context).pop(song),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
