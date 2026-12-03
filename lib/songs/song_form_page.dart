import 'package:flutter/material.dart';

import '../core/json/json_read.dart';
import '../core/network/json_api.dart';
import '../core/theme/app_colors.dart';
import '../presentation/widgets/app_text_field.dart';
import '../presentation/widgets/feature_page.dart';
import '../presentation/widgets/primary_button.dart';
import 'song.dart';
import 'song_api.dart';

class SongFormPage extends StatefulWidget {
  const SongFormPage({
    super.key,
    required this.api,
    required this.onBack,
    required this.onSaved,
    this.song,
  });

  final SongApi api;
  final VoidCallback onBack;
  final VoidCallback onSaved;
  final Song? song;

  @override
  State<SongFormPage> createState() => _SongFormPageState();
}

class _SongFormPageState extends State<SongFormPage> {
  late final TextEditingController _title;
  late final TextEditingController _artist;
  late final TextEditingController _key;
  late final TextEditingController _lyrics;
  late final TextEditingController _url;
  bool _saving = false;
  String? _error;

  bool get _editing => widget.song != null;

  @override
  void initState() {
    super.initState();
    final song = widget.song;
    _title = TextEditingController(text: song?.title ?? '');
    _artist = TextEditingController(text: song?.artist ?? '');
    _key = TextEditingController(text: song?.musicalKey ?? '');
    _lyrics = TextEditingController(text: song?.lyrics ?? '');
    _url = TextEditingController(text: song?.referenceUrl ?? '');
  }

  @override
  void dispose() {
    _title.dispose();
    _artist.dispose();
    _key.dispose();
    _lyrics.dispose();
    _url.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'El título es obligatorio.');
      return;
    }
    final url = blankToNull(_url.text);
    if (url != null && !isHttpUrl(url)) {
      setState(
        () => _error = 'El enlace debe ser una URL HTTP o HTTPS válida.',
      );
      return;
    }

    final artist = blankToNull(_artist.text);
    final musicalKey = blankToNull(_key.text);
    final lyrics = blankToNull(_lyrics.text);
    setState(() {
      _saving = true;
      _error = null;
    });
    final body = {
      'title': title,
      'artist': artist,
      'musical_key': musicalKey,
      'lyrics': lyrics,
      'reference_url': url,
    };
    try {
      final song = widget.song;
      if (song == null) {
        await widget.api.create(
          title: title,
          artist: artist,
          musicalKey: musicalKey,
          lyrics: lyrics,
          referenceUrl: url,
        );
      } else {
        await widget.api.update(song.id, body);
      }
      if (!mounted) return;
      widget.onSaved();
    } on ApiCallException catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'No se pudo guardar la canción.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return FeaturePage(
      title: _editing ? 'Editar canción' : 'Nueva canción',
      onBack: _saving ? () {} : widget.onBack,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          AppTextField(label: 'Título', controller: _title),
          const SizedBox(height: 16),
          AppTextField(label: 'Artista', controller: _artist),
          const SizedBox(height: 16),
          AppTextField(label: 'Tonalidad', controller: _key),
          const SizedBox(height: 16),
          AppTextField(
            label: 'Letra',
            controller: _lyrics,
            maxLines: 6,
          ),
          const SizedBox(height: 16),
          AppTextField(
            label: 'Enlace de referencia',
            controller: _url,
            keyboardType: TextInputType.url,
          ),
          if (_error != null) ...[
            const SizedBox(height: 16),
            Text(
              _error!,
              style: const TextStyle(color: AppColors.error, fontSize: 13),
            ),
          ],
          const SizedBox(height: 24),
          PrimaryButton(
            label: _editing ? 'Guardar cambios' : 'Registrar canción',
            isLoading: _saving,
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}
