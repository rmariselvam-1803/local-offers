import 'package:flutter/material.dart';

import '../posts/post_repository.dart';
import '../widgets/post_photo.dart';

class ShopProfileEditor extends StatefulWidget {
  const ShopProfileEditor({super.key, required this.profile});

  final Map<String, dynamic> profile;

  @override
  State<ShopProfileEditor> createState() => _ShopProfileEditorState();
}

class _ShopProfileEditorState extends State<ShopProfileEditor> {
  final _form = GlobalKey<FormState>();
  final _values = <String, String>{};
  final _photos = <String, String>{};
  bool _picking = false;
  bool _saving = false;
  String? _error;
  bool _locating = false;
  final _coordinates = TextEditingController();

  @override
  void initState() {
    super.initState();
    final location = widget.profile['location'] as Map?;
    if (location != null) {
      _coordinates.text = '${location['latitude']}, ${location['longitude']}';
    }
  }

  Map<String, double>? _parseLocation(String value) {
    final parts = value.split(',');
    if (parts.length != 2) return null;
    final latitude = double.tryParse(parts.first.trim());
    final longitude = double.tryParse(parts.last.trim());
    if (latitude == null ||
        longitude == null ||
        !latitude.isFinite ||
        !longitude.isFinite ||
        latitude.abs() > 90 ||
        longitude.abs() > 180) return null;
    return {'latitude': latitude, 'longitude': longitude};
  }

  Future<void> _useLocation() async {
    setState(() {
      _locating = true;
      _error = null;
    });
    try {
      final location = await currentShopLocation();
      if (mounted) {
        _coordinates.text = '${location['latitude']}, ${location['longitude']}';
      }
    } catch (_) {
      if (mounted)
        setState(() => _error =
            'Could not get your location. Allow location access or paste the shop coordinates.');
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _save() async {
    if (_saving || _locating || !_form.currentState!.validate()) return;
    _form.currentState!.save();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await fetchOwnShop({
        ..._values,
        ..._photos,
        'location': _parseLocation(_coordinates.text.trim()),
      });
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Could not save your shop profile. Please try again.';
        });
      }
    }
  }

  Future<void> _pick(String kind) async {
    setState(() => _picking = true);
    try {
      final photos = await choosePostPhotos(1);
      if (!mounted) {
        releasePostPhotos(photos);
        return;
      }
      if (photos.isEmpty) return;
      final old = _photos[kind];
      if (old != null) releasePostPhotos([old]);
      setState(() {
        _photos[kind] = photos.first;
        _error = null;
      });
    } catch (_) {
      if (mounted)
        setState(() => _error = 'Choose a supported photo and try again.');
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  @override
  void dispose() {
    _coordinates.dispose();
    releasePostPhotos(_photos.values.toList());
    super.dispose();
  }

  Widget _photo(String kind, String label, double height) {
    final url = _photos[kind] ?? widget.profile['${kind}Url'] as String?;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (url != null)
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: PostPhoto(url,
                height: height,
                width: kind == 'avatar' ? height : double.infinity),
          ),
        OutlinedButton.icon(
          onPressed: _picking || _saving ? null : () => _pick(kind),
          icon: const Icon(Icons.add_photo_alternate_outlined),
          label: Text(label),
        ),
      ],
    );
  }

  Widget _field(String key, String label, int max, {int lines = 1}) =>
      TextFormField(
        initialValue: widget.profile[key] as String? ?? '',
        enabled: !_saving,
        maxLength: max,
        maxLines: lines,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          labelText: label,
          alignLabelWithHint: lines > 1,
          border: const OutlineInputBorder(),
        ),
        validator: key == 'name' || key == 'area'
            ? (value) => (value ?? '').trim().isEmpty ? 'Enter $label' : null
            : null,
        onSaved: (value) => _values[key] = (value ?? '').trim(),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
            backgroundColor: Colors.white,
            title: const Text('Edit shop profile')),
        body: SafeArea(
          child: Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text('These details appear on your public shop profile.',
                    style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 20),
                _photo('avatar', 'Choose profile photo', 72),
                const SizedBox(height: 12),
                _photo('banner', 'Choose banner', 120),
                const SizedBox(height: 16),
                _field('name', 'Shop name', 100),
                const SizedBox(height: 8),
                _field('category', 'Category', 80),
                const SizedBox(height: 8),
                _field('area', 'Shop area', 120),
                OutlinedButton.icon(
                  onPressed: _locating || _saving ? null : _useLocation,
                  icon: const Icon(Icons.my_location),
                  label: Text(_locating
                      ? 'Getting location…'
                      : 'Capture live shop location'),
                ),
                TextFormField(
                  controller: _coordinates,
                  enabled: !_saving && !_locating,
                  decoration: const InputDecoration(
                    labelText: 'Shop location pin',
                    helperText:
                        'Capture this at your shop or paste its Google Maps coordinates.',
                    helperMaxLines: 2,
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    final text = (value ?? '').trim();
                    if (text.isEmpty) return 'Capture or enter your shop pin.';
                    return _parseLocation(text) == null
                        ? 'Enter valid latitude, longitude coordinates.'
                        : null;
                  },
                ),
                const SizedBox(height: 8),
                _field('description', 'About your shop', 1000, lines: 5),
                if (_error != null)
                  Text(_error!,
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.error)),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _saving || _picking || _locating ? null : _save,
                  child: Text(_saving ? 'Saving…' : 'Save profile'),
                ),
              ],
            ),
          ),
        ),
      );
}
