import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/network/json_api.dart';
import '../core/theme/app_colors.dart';
import '../presentation/widgets/feature_page.dart';
import '../rehearsals/rehearsal_widgets.dart';
import 'song.dart';
import 'song_api.dart';
import 'song_form_page.dart';

class SongDetailPage extends StatefulWidget {
  const SongDetailPage({super.key, required this.api, required this.songId});

  final SongApi api;
  final int songId;

  @override
  State<SongDetailPage> createState() => _SongDetailPageState();
}

class _SongDetailPageState extends State<SongDetailPage> {
  Song? _song;
  bool _loading = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = _song == null;
      _error = null;
    });
    try {
      final song = await widget.api.fetchDetail(widget.songId);
      if (!mounted) return;
      setState(() {
        _song = song;
        _loading = false;
      });
    } on ApiCallException catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = _song == null ? error.message : _error;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = _song == null ? 'No se pudo cargar la canción.' : _error;
      });
    }
  }

  Future<void> _edit() async {
    final song = _song;
    if (song == null || _busy) return;
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (routeContext) => SongFormPage(
          api: widget.api,
          song: song,
          onBack: () => Navigator.of(routeContext).pop(),
          onSaved: () => Navigator.of(routeContext).pop(true),
        ),
      ),
    );
    if (saved == true) await _load();
  }

  Future<void> _delete() async {
    if (_busy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: const Text(
            'Eliminar canción',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          content: const Text('¿Seguro que quieres eliminar esta canción?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: TextButton.styleFrom(foregroundColor: AppColors.error),
              child: const Text('Eliminar'),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await widget.api.delete(widget.songId);
      if (!mounted) return;
      Navigator.of(context).pop();
    } on ApiCallException catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo eliminar la canción.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final song = _song;
    return FeaturePage(
      title: 'Canción',
      onBack: () => Navigator.of(context).pop(),
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : song == null
          ? FeatureMessage(
              text: _error ?? 'No se pudo cargar la canción.',
              action: 'Reintentar',
              onAction: _load,
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                RoundedCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        song.title,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (song.artist != null) _line('Artista', song.artist!),
                      if (song.musicalKey != null)
                        _line('Tonalidad', song.musicalKey!),
                      if (song.referenceUrl != null) ...[
                        const SizedBox(height: 10),
                        const Text(
                          'Referencia',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        SelectableText(
                          song.referenceUrl!,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.link,
                          ),
                        ),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: () async {
                              await Clipboard.setData(
                                ClipboardData(text: song.referenceUrl!),
                              );
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Enlace copiado.'),
                                ),
                              );
                            },
                            icon: const Icon(Icons.copy_rounded, size: 16),
                            label: const Text('Copiar enlace'),
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _busy ? null : _delete,
                              icon: const Icon(Icons.delete_outline),
                              label: const Text('Eliminar'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.error,
                                side: const BorderSide(color: AppColors.error),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: _busy ? null : _edit,
                              icon: const Icon(Icons.edit_outlined),
                              label: const Text('Editar'),
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.black,
                                foregroundColor: AppColors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Letra',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Text(
                  song.lyrics ?? 'Esta canción no tiene letra.',
                  style: const TextStyle(fontSize: 14, height: 1.4),
                ),
              ],
            ),
    );
  }

  Widget _line(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text.rich(
        TextSpan(
          style: const TextStyle(fontSize: 13),
          children: [
            TextSpan(
              text: '$label: ',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            TextSpan(text: value),
          ],
        ),
      ),
    );
  }
}
