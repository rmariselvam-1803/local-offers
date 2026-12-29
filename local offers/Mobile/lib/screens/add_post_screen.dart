import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../subscription.dart';
import '../music/post_music.dart';
import '../widgets/post_music_card.dart';
import '../posts/post_repository.dart';
import '../account_settings.dart';
import '../widgets/post_photo.dart';
import '../widgets/home_post_feed.dart';
import '../widgets/account_nav_bar.dart';
import 'owner_profile_screen.dart';
import 'subscription_screen.dart';
import 'search_offers_screen.dart';

void openAddPost(BuildContext context) {
  if (!ShopSubscription.active.value) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Subscribe to add a post')),
    );
    openOwnerSubscription(context);
    return;
  }
  Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => const AddPostScreen()),
  );
}

const _samplePhotos = <String>[
  'assets/images/add_photo_1.png',
  'assets/images/add_photo_2.png',
  'assets/images/add_photo_3.png',
];

class AddPostScreen extends StatefulWidget {
  const AddPostScreen({super.key, this.music, this.publish = publishPost});

  final PostMusicController? music;
  final Future<Map<String, dynamic>> Function(Map<String, dynamic>) publish;

  @override
  State<AddPostScreen> createState() => _AddPostScreenState();
}

class _AddPostScreenState extends State<AddPostScreen> {
  int _step = 0;
  bool _publishing = false;
  Map<String, dynamic>? _published;
  String _requestId = newPostRequestId();
  late final _music = widget.music ?? createPostMusic();
  final _photos = <String>[..._samplePhotos];
  final _title = TextEditingController(
    text:
        'Branded Shirts Flat 50% OFF! 😍\nAll major brands available.\nVisit our store now!',
  );
  final _category = TextEditingController();
  final _price = TextEditingController(text: '499');
  final _details = TextEditingController(
    text: 'Flat 50% OFF on Branded Shirts.\nAll sizes available. Hurry up!',
  );
  bool _showPrice = true;
  bool _showPeriod = true;
  DateTime _start = DateTime(2026, 10, 1);
  DateTime _end = DateTime(2026, 10, 31);

  static const _red = Color(0xFFFF2B3A);

  @override
  void dispose() {
    releasePostPhotos(_photos);
    _music.dispose();
    _title.dispose();
    _category.dispose();
    _price.dispose();
    _details.dispose();
    super.dispose();
  }

  void _back() {
    if (_publishing) return;
    _music.pause();
    if (_step > 0) {
      setState(() => _step -= 1);
      return;
    }
    Navigator.of(context).pop();
  }

  Future<void> _choosePhotos() async {
    try {
      final replace = _photos.length == 3;
      final selected = await choosePostPhotos(replace ? 3 : 3 - _photos.length);
      if (!mounted) {
        releasePostPhotos(selected);
        return;
      }
      if (selected.isEmpty) return;
      if (replace) {
        releasePostPhotos(_photos);
      }
      setState(() {
        if (replace) _photos.clear();
        _photos.addAll(selected);
      });
    } catch (error) {
      if (mounted) _toast(error.toString());
    }
  }

  void _next() {
    _music.pause();
    if (_step == 0) {
      if (_photos.isEmpty) {
        _toast('Choose at least one photo');
        return;
      }
      setState(() => _step = 1);
      return;
    }
    if (_step == 1) {
      if (_title.text.trim().isEmpty) {
        _toast('Enter the title');
        return;
      }
      if (_category.text.trim().isEmpty) {
        _toast('Select or type a category');
        return;
      }
      setState(() => _step = 2);
      return;
    }
    _publish();
  }

  Future<void> _publish() async {
    if (_publishing) return;
    setState(() => _publishing = true);
    try {
      final post = await widget.publish({
        'requestId': _requestId,
        'shop': ownerSettings.name,
        'title': _title.text.trim(),
        'category': _category.text.trim(),
        'price': _price.text.trim(),
        'details': _details.text.trim(),
        'showPrice': _showPrice,
        'showPeriod': _showPeriod,
        'startDate': _start.toIso8601String().split('T').first,
        'endDate': _end.toIso8601String().split('T').first,
        'photos': List<String>.from(_photos),
        'musicUrl': _music.sourceUrl,
        'musicName': _music.name,
      });
      if (mounted) {
        setState(() {
          _published = post;
          _step = 3;
        });
      }
    } catch (error) {
      if (mounted) _toast(error.toString());
    } finally {
      if (mounted) setState(() => _publishing = false);
    }
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final light = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: 'Poppins',
      fontFamilyFallback: const ['Segoe UI', 'Roboto'],
      scaffoldBackgroundColor: Colors.white,
    );
    return Theme(
      data: light,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Scaffold(
          backgroundColor: Colors.white,
          body: AbsorbPointer(
              absorbing: _publishing,
              child: Column(
                children: [
                  Expanded(
                    child: SafeArea(
                      bottom: false,
                      child: _step == 3
                          ? _PublishedPage(
                              onBack: () =>
                                  popToHome(context, AccountKind.owner),
                              onView: () {
                                if (_published != null) {
                                  openStoredPost(context, _published!);
                                }
                              },
                              onAnother: () {
                                _music.clear();
                                setState(() {
                                  _requestId = newPostRequestId();
                                  _published = null;
                                  _step = 0;
                                });
                              },
                            )
                          : ListView(
                              padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
                              children: [
                                _Header(onBack: _back),
                                const SizedBox(height: 8),
                                _Stepper(
                                    step: _step,
                                    onTap: (index) {
                                      _music.pause();
                                      if (index < _step) {
                                        setState(() => _step = index);
                                      }
                                    }),
                                const SizedBox(height: 14),
                                if (_step == 0) ...[
                                  _SelectCard(onChoose: _choosePhotos),
                                  const SizedBox(height: 16),
                                  _SelectedHeader(
                                      count: _photos.length,
                                      onClear: () {
                                        releasePostPhotos(_photos);
                                        setState(_photos.clear);
                                      }),
                                  const SizedBox(height: 8),
                                  if (_photos.isEmpty)
                                    const Padding(
                                      padding:
                                          EdgeInsets.symmetric(vertical: 18),
                                      child: Center(
                                          child: Text('No photos selected',
                                              style: TextStyle(
                                                  color: Color(0xFF9AA0A8)))),
                                    )
                                  else
                                    Row(
                                      children: [
                                        for (var i = 0;
                                            i < _photos.length;
                                            i++) ...[
                                          if (i > 0) const SizedBox(width: 8),
                                          Expanded(
                                            child: _PhotoTile(
                                              image: _photos[i],
                                              onRemove: () {
                                                releasePostPhotos([_photos[i]]);
                                                setState(
                                                    () => _photos.removeAt(i));
                                              },
                                            ),
                                          ),
                                        ],
                                        for (var i = _photos.length;
                                            i < 3;
                                            i++) ...[
                                          const SizedBox(width: 8),
                                          const Expanded(child: SizedBox()),
                                        ],
                                      ],
                                    ),
                                  const SizedBox(height: 14),
                                  PostMusicCard(music: _music),
                                  const SizedBox(height: 14),
                                  const _Guidelines(),
                                ] else if (_step == 1)
                                  _DetailsForm(
                                    title: _title,
                                    category: _category,
                                    price: _price,
                                    details: _details,
                                    showPrice: _showPrice,
                                    showPeriod: _showPeriod,
                                    start: _start,
                                    end: _end,
                                    onChanged: () => setState(() {}),
                                    onShowPrice: (value) =>
                                        setState(() => _showPrice = value),
                                    onShowPeriod: (value) =>
                                        setState(() => _showPeriod = value),
                                    onStart: (value) =>
                                        setState(() => _start = value),
                                    onEnd: (value) =>
                                        setState(() => _end = value),
                                  )
                                else
                                  _Preview(
                                    music: _music,
                                    photos: _photos,
                                    title: _title.text,
                                    category: _category.text,
                                    price: _showPrice ? _price.text : '',
                                    details: _details.text,
                                    showPeriod: _showPeriod,
                                    start: _start,
                                    end: _end,
                                  ),
                                const SizedBox(height: 16),
                                if (_step == 1)
                                  _DetailButtons(onBack: _back, onNext: _next)
                                else if (_step == 2)
                                  _PublishButtons(
                                      onBack: _back,
                                      onPublish: _next,
                                      busy: _publishing)
                                else
                                  SizedBox(
                                    height: 52,
                                    width: double.infinity,
                                    child: FilledButton(
                                      style: FilledButton.styleFrom(
                                        backgroundColor: _red,
                                        shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(12)),
                                      ),
                                      onPressed: _next,
                                      child: Text(
                                        _step == 2 ? 'Post' : 'Next    →',
                                        style: const TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.only(
                        bottom: MediaQuery.paddingOf(context).bottom),
                    child: AccountNavBar(
                      account: AccountKind.owner,
                      searchSelected: false,
                      addPostActive: true,
                      onHome: () {
                        _music.pause();
                        popToHome(context, AccountKind.owner);
                      },
                      onSearch: () {
                        _music.pause();
                        openSearchOffers(context, account: AccountKind.owner);
                      },
                      onProfile: () {
                        _music.pause();
                        openOwnerProfile(context);
                      },
                      onAddPost: () {
                        _music.pause();
                        setState(() => _step = 0);
                      },
                    ),
                  ),
                ],
              )),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          onPressed: onBack,
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              size: 20, color: Color(0xFF1A1A1A)),
        ),
        const Expanded(
          child: Text(
            'Add Post',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1A1A1A)),
          ),
        ),
        const SizedBox(width: 48),
      ],
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({required this.step, required this.onTap});

  final int step;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 62,
      child: Stack(
        children: [
          Positioned(
            left: 48,
            right: 48,
            top: 13,
            child: Row(
              children: [
                Expanded(
                    child:
                        Container(height: 3, color: const Color(0xFFFF2B3A))),
                const SizedBox(width: 36),
                Expanded(
                    child: Container(
                        height: 3,
                        color: step > 1
                            ? const Color(0xFFFF2B3A)
                            : const Color(0xFFE4E6EB))),
              ],
            ),
          ),
          Row(
            children: [
              _StepDot(
                  number: '1',
                  label: 'Add Media',
                  active: step == 0,
                  done: step > 0,
                  onTap: () => onTap(0)),
              const Spacer(),
              _StepDot(
                  number: '2',
                  label: 'Details',
                  active: step == 1,
                  done: step > 1,
                  onTap: () => onTap(1)),
              const Spacer(),
              _StepDot(
                  number: '3',
                  label: 'Preview',
                  active: step == 2,
                  done: false,
                  onTap: () => onTap(2)),
            ],
          ),
        ],
      ),
    );
  }
}

class _StepDot extends StatelessWidget {
  const _StepDot({
    required this.number,
    required this.label,
    required this.active,
    required this.done,
    required this.onTap,
  });

  final String number;
  final String label;
  final bool active;
  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final on = active || done;
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 78,
        child: Column(
          children: [
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: on ? const Color(0xFFFF2B3A) : const Color(0xFFECEEF2),
                shape: BoxShape.circle,
              ),
              child: Text(
                number,
                style: TextStyle(
                  color: on ? Colors.white : const Color(0xFF9AA0A8),
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: active || done
                    ? const Color(0xFFFF2B3A)
                    : const Color(0xFFB0B4BC),
                fontWeight: active || done ? FontWeight.w700 : FontWeight.w500,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectCard extends StatelessWidget {
  const _SelectCard({required this.onChoose});

  final VoidCallback onChoose;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: const _DashedPainter(),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 22, 18, 16),
        child: Column(
          children: [
            const Icon(Icons.image_outlined,
                size: 42, color: Color(0xFF8E97A3)),
            const SizedBox(height: 8),
            const Text('Select Photos',
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1A1A1A))),
            const SizedBox(height: 4),
            const Text(
              'Upload product photos, offers or shop updates',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFF9AA0A8), fontSize: 13),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 44,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFFF2B3A),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                ),
                onPressed: onChoose,
                icon: const Icon(Icons.image_outlined,
                    color: Colors.white, size: 18),
                label: const Text('Choose Photos',
                    style: TextStyle(
                        fontWeight: FontWeight.w700, color: Colors.white)),
              ),
            ),
            const SizedBox(height: 10),
            const Text('You can upload up to 3 photos',
                style: TextStyle(color: Color(0xFFB0B4BC), fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

class _DashedPainter extends CustomPainter {
  const _DashedPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(
          Offset.zero & size, const Radius.circular(16)));
    final paint = Paint()
      ..color = const Color(0xFFD7DBE2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = (distance + 6).clamp(0, metric.length).toDouble();
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance += 11;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SelectedHeader extends StatelessWidget {
  const _SelectedHeader({required this.count, required this.onClear});

  final int count;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text('Selected Photos ($count/3)',
            style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 15,
                color: Color(0xFF1A1A1A))),
        const Spacer(),
        GestureDetector(
          onTap: onClear,
          child: const Text('Clear All',
              style: TextStyle(
                  color: Color(0xFFFF2B3A), fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({required this.image, required this.onRemove});

  final String image;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: AspectRatio(
        aspectRatio: 1,
        child: Stack(
          fit: StackFit.expand,
          children: [
            PostPhoto(image, fit: BoxFit.cover),
            Positioned(
              top: 4,
              right: 4,
              child: GestureDetector(
                onTap: onRemove,
                child: const SizedBox(width: 26, height: 26),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Guidelines extends StatelessWidget {
  const _Guidelines();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
          color: const Color(0xFFFFF6EA),
          borderRadius: BorderRadius.circular(14)),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.lightbulb_outline, color: Color(0xFFF5B400), size: 18),
              SizedBox(width: 6),
              Text('Photo Guidelines',
                  style: TextStyle(
                      fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A))),
            ],
          ),
          SizedBox(height: 8),
          _GuideLine('Use clear and high quality images'),
          _GuideLine('Portrait images (9:16) work best'),
          _GuideLine('Show product clearly'),
          _GuideLine('Maximum 3 photos per post'),
        ],
      ),
    );
  }
}

class _GuideLine extends StatelessWidget {
  const _GuideLine(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          const Icon(Icons.check_circle, color: Color(0xFF22C55E), size: 16),
          const SizedBox(width: 6),
          Text(text,
              style: const TextStyle(fontSize: 13, color: Color(0xFF3A3A3A))),
        ],
      ),
    );
  }
}

class _DetailsForm extends StatelessWidget {
  const _DetailsForm({
    required this.title,
    required this.category,
    required this.price,
    required this.details,
    required this.showPrice,
    required this.showPeriod,
    required this.start,
    required this.end,
    required this.onChanged,
    required this.onShowPrice,
    required this.onShowPeriod,
    required this.onStart,
    required this.onEnd,
  });

  final TextEditingController title;
  final TextEditingController category;
  final TextEditingController price;
  final TextEditingController details;
  final bool showPrice;
  final bool showPeriod;
  final DateTime start;
  final DateTime end;
  final VoidCallback onChanged;
  final ValueChanged<bool> onShowPrice;
  final ValueChanged<bool> onShowPeriod;
  final ValueChanged<DateTime> onStart;
  final ValueChanged<DateTime> onEnd;

  static const _categories = [
    'Fashion',
    'Food',
    'Grocery',
    'Electronics',
    'Beauty',
    'Shirts',
    'Textiles'
  ];

  Future<void> _pickDate(BuildContext context, DateTime current,
      ValueChanged<DateTime> onPick) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
    );
    if (picked != null) onPick(picked);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _FieldLabel('Title / Caption', requiredMark: true),
        const SizedBox(height: 8),
        _BoxField(
          child: TextField(
            controller: title,
            onChanged: (_) => onChanged(),
            maxLength: 500,
            minLines: 3,
            maxLines: 4,
            style: const TextStyle(color: Color(0xFF1A1A1A), fontSize: 14),
            decoration: const InputDecoration(
                border: InputBorder.none, counterText: '', isCollapsed: true),
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: Text('${title.text.length}/500',
              style: const TextStyle(color: Color(0xFFB0B4BC), fontSize: 12)),
        ),
        const SizedBox(height: 8),
        const _FieldLabel('Category', requiredMark: true),
        const SizedBox(height: 8),
        DropdownMenu<String>(
          controller: category,
          width: MediaQuery.sizeOf(context).width - 32,
          hintText: 'Select or type category',
          enableFilter: true,
          requestFocusOnTap: true,
          trailingIcon: const Icon(Icons.keyboard_arrow_down_rounded,
              color: Color(0xFF6B7280)),
          textStyle: const TextStyle(color: Color(0xFF1A1A1A), fontSize: 14),
          inputDecorationTheme: InputDecorationTheme(
            hintStyle: const TextStyle(color: Color(0xFFB0B4BC)),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFE5E7EB))),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFE5E7EB))),
          ),
          onSelected: (_) => onChanged(),
          dropdownMenuEntries: [
            for (final item in _categories)
              DropdownMenuEntry(value: item, label: item)
          ],
        ),
        const SizedBox(height: 4),
        const Text('Type and select or create your own category',
            style: TextStyle(color: Color(0xFFB0B4BC), fontSize: 12)),
        const SizedBox(height: 14),
        const _FieldLabel('Price (Optional)'),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _BoxField(
                child: TextField(
                  controller: price,
                  onChanged: (_) => onChanged(),
                  maxLength: 30,
                  style: const TextStyle(
                      color: Color(0xFF1A1A1A), fontWeight: FontWeight.w600),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    isCollapsed: true,
                    hintText: '699 to 999rs',
                    counterText: '',
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            _CheckRow(
                checked: showPrice,
                label: 'Show price on post',
                onTap: () => onShowPrice(!showPrice)),
          ],
        ),
        const SizedBox(height: 14),
        const _FieldLabel('Offer Details (Optional)'),
        const SizedBox(height: 8),
        _BoxField(
          child: TextField(
            controller: details,
            onChanged: (_) => onChanged(),
            maxLength: 200,
            minLines: 3,
            maxLines: 4,
            style: const TextStyle(color: Color(0xFF1A1A1A), fontSize: 14),
            decoration: const InputDecoration(
                border: InputBorder.none, counterText: '', isCollapsed: true),
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: Text('${details.text.length}/200',
              style: const TextStyle(color: Color(0xFFB0B4BC), fontSize: 12)),
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
          decoration: BoxDecoration(
              color: const Color(0xFFFFF1F3),
              borderRadius: BorderRadius.circular(14)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _FieldLabel('Offer Period', requiredMark: true),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                      child: _DateBox(
                          label: 'Start Date',
                          value: _formatDate(start),
                          onTap: () => _pickDate(context, start, onStart))),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Icon(Icons.arrow_forward,
                        size: 16, color: Color(0xFF9AA0A8)),
                  ),
                  Expanded(
                      child: _DateBox(
                          label: 'End Date',
                          value: _formatDate(end),
                          onTap: () => _pickDate(context, end, onEnd))),
                ],
              ),
              const SizedBox(height: 10),
              _CheckRow(
                  checked: showPeriod,
                  label: 'Show offer period on post',
                  onTap: () => onShowPeriod(!showPeriod)),
            ],
          ),
        ),
      ],
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text, {this.requiredMark = false});

  final String text;
  final bool requiredMark;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        text: text,
        style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 15,
            color: Color(0xFF1A1A1A)),
        children: [
          if (requiredMark)
            const TextSpan(
                text: ' *', style: TextStyle(color: Color(0xFFFF2B3A))),
        ],
      ),
    );
  }
}

class _BoxField extends StatelessWidget {
  const _BoxField({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: child),
    );
  }
}

class _CheckRow extends StatelessWidget {
  const _CheckRow(
      {required this.checked, required this.label, required this.onTap});

  final bool checked;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 20,
            height: 20,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: checked ? const Color(0xFFFF2B3A) : Colors.white,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: const Color(0xFFFF2B3A), width: 1.4),
            ),
            child: checked
                ? const Icon(Icons.check, size: 14, color: Colors.white)
                : null,
          ),
          const SizedBox(width: 8),
          Text(label,
              style: const TextStyle(
                  color: Color(0xFF1A1A1A),
                  fontSize: 13,
                  fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}

class _DateBox extends StatelessWidget {
  const _DateBox(
      {required this.label, required this.value, required this.onTap});

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE5E7EB)),
          ),
          child: Row(
            children: [
              const Icon(Icons.calendar_today_outlined,
                  size: 16, color: Color(0xFF6B7280)),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: const TextStyle(
                          color: Color(0xFF9AA0A8), fontSize: 11)),
                  Text(value,
                      style: const TextStyle(
                          color: Color(0xFF1A1A1A),
                          fontWeight: FontWeight.w700,
                          fontSize: 13)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailButtons extends StatelessWidget {
  const _DetailButtons({required this.onBack, required this.onNext});

  final VoidCallback onBack;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          flex: 4,
          child: SizedBox(
            height: 52,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFF3F4F6),
                foregroundColor: const Color(0xFF1A1A1A),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: onBack,
              icon: const Icon(Icons.arrow_back, size: 18),
              label: const Text('Back',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 6,
          child: SizedBox(
            height: 52,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFFF2B3A),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: onNext,
              child: const Text('Next    →',
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                      color: Colors.white)),
            ),
          ),
        ),
      ],
    );
  }
}

String _formatDate(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec'
  ];
  final day = date.day.toString().padLeft(2, '0');
  return '$day ${months[date.month - 1]} ${date.year}';
}

class _Preview extends StatefulWidget {
  const _Preview({
    required this.music,
    required this.photos,
    required this.title,
    required this.category,
    required this.price,
    required this.details,
    required this.showPeriod,
    required this.start,
    required this.end,
  });

  final List<String> photos;
  final PostMusicController music;
  final String title;
  final String category;
  final String price;
  final String details;
  final bool showPeriod;
  final DateTime start;
  final DateTime end;

  @override
  State<_Preview> createState() => _PreviewState();
}

class _PreviewState extends State<_Preview> {
  int _index = 0;
  late final PageController _page = PageController(viewportFraction: 0.42);

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  List<String> get _slides => widget.photos;

  void _move(int delta) {
    final count = _slides.length;
    if (count == 0) return;
    final next = (_index + delta + count) % count;
    _page.animateToPage(next,
        duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
  }

  @override
  Widget build(BuildContext context) {
    final slides = _slides;
    final lines = widget.title
        .split('\n')
        .where((line) => line.trim().isNotEmpty)
        .toList();
    final headline = lines.isEmpty ? 'Your offer' : lines.first;
    final subtitle = lines.length > 1 ? lines.skip(1).join(' ') : '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
              color: const Color(0xFFF3F7FF),
              borderRadius: BorderRadius.circular(12)),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.remove_red_eye_outlined,
                  size: 18, color: Color(0xFF3B82F6)),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'This is how your post will look on your shop page.\nPlease review and confirm.',
                  style: TextStyle(
                      color: Color(0xFF3A4A66), fontSize: 13, height: 1.35),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFEDEFF3)),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFE5E7EB)),
                      ),
                      child: const Icon(Icons.storefront_outlined,
                          size: 18, color: Color(0xFF1A1A1A)),
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Trendy Fashion',
                              style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF1A1A1A))),
                          Text('Just now',
                              style: TextStyle(
                                  color: Color(0xFF9AA0A8), fontSize: 12)),
                        ],
                      ),
                    ),
                    PopupMenuButton<String>(
                      icon: const Icon(Icons.more_horiz,
                          color: Color(0xFF1A1A1A)),
                      color: Colors.white,
                      onSelected: (value) {
                        if (value == 'edit') {
                          ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content:
                                      Text('Go back to edit the details')));
                        }
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(
                            value: 'edit', child: Text('Edit details')),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 210,
                  child: Stack(
                    children: [
                      PageView.builder(
                        controller: _page,
                        itemCount: slides.length,
                        onPageChanged: (value) =>
                            setState(() => _index = value),
                        itemBuilder: (context, index) {
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child:
                                  PostPhoto(slides[index], fit: BoxFit.contain),
                            ),
                          );
                        },
                      ),
                      Positioned(
                          left: 0,
                          top: 0,
                          bottom: 0,
                          child: _ArrowButton(
                              icon: Icons.chevron_left,
                              onTap: () => _move(-1))),
                      Positioned(
                          right: 0,
                          top: 0,
                          bottom: 0,
                          child: _ArrowButton(
                              icon: Icons.chevron_right,
                              onTap: () => _move(1))),
                      Positioned(
                        right: 10,
                        bottom: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                              color: const Color(0xFF1A1A1A),
                              borderRadius: BorderRadius.circular(6)),
                          child: Text(
                            '${_index + 1}/${slides.length}',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < slides.length; i++)
                      GestureDetector(
                        onTap: () => _page.animateToPage(i,
                            duration: const Duration(milliseconds: 250),
                            curve: Curves.easeOut),
                        child: Container(
                          width: 7,
                          height: 7,
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          decoration: BoxDecoration(
                            color: i == _index
                                ? const Color(0xFFFF2B3A)
                                : const Color(0xFFD9DDE3),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                PostMusicCard(music: widget.music, preview: true),
                if (widget.music.name != null) const SizedBox(height: 10),
                Text(headline,
                    style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1A1A1A))),
                if (subtitle.isNotEmpty)
                  Text(subtitle,
                      style: const TextStyle(
                          color: Color(0xFF6B7280), fontSize: 13, height: 1.3)),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFEDEFF3)),
                  ),
                  child: Row(
                    children: [
                      _InfoBit(
                          icon: Icons.sell_outlined,
                          label: 'Category',
                          value: widget.category.isEmpty
                              ? 'Shirts'
                              : widget.category),
                      _InfoBit(
                          icon: Icons.currency_rupee,
                          label: 'Price',
                          value: widget.price.trim().isEmpty
                              ? '-'
                              : formatPostPrice(widget.price.trim())),
                      if (widget.showPeriod)
                        _InfoBit(
                          icon: Icons.calendar_today_outlined,
                          label: 'Offer Period',
                          value:
                              '${_formatDate(widget.start)}\n- ${_formatDate(widget.end)}',
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                      color: const Color(0xFFFFF1F3),
                      borderRadius: BorderRadius.circular(12)),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.percent,
                          color: Color(0xFFFF2B3A), size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Offer Details',
                                style: TextStyle(
                                    color: Color(0xFF9AA0A8), fontSize: 12)),
                            Text(widget.details,
                                style: const TextStyle(
                                    color: Color(0xFF1A1A1A),
                                    fontSize: 13,
                                    height: 1.3)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ArrowButton extends StatelessWidget {
  const _ArrowButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Material(
        color: Colors.white,
        shape: const CircleBorder(),
        elevation: 1,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
              width: 28,
              height: 28,
              child: Icon(icon, size: 20, color: const Color(0xFF1A1A1A))),
        ),
      ),
    );
  }
}

class _InfoBit extends StatelessWidget {
  const _InfoBit(
      {required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: const Color(0xFFFF2B3A)),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        color: Color(0xFF9AA0A8), fontSize: 11)),
                Text(value,
                    style: const TextStyle(
                        color: Color(0xFF1A1A1A),
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                        height: 1.25)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PublishButtons extends StatelessWidget {
  const _PublishButtons(
      {required this.onBack, required this.onPublish, this.busy = false});

  final VoidCallback onBack;
  final VoidCallback onPublish;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          flex: 4,
          child: SizedBox(
            height: 52,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFF3F4F6),
                foregroundColor: const Color(0xFF1A1A1A),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: onBack,
              icon: const Icon(Icons.arrow_back, size: 18),
              label: const Text('Back',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 6,
          child: SizedBox(
            height: 52,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFFF2B3A),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: busy ? null : onPublish,
              icon:
                  const Icon(Icons.send_rounded, size: 16, color: Colors.white),
              label: Text(busy ? 'Publishing…' : 'Publish Post',
                  style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: Colors.white)),
            ),
          ),
        ),
      ],
    );
  }
}

class _PublishedPage extends StatelessWidget {
  const _PublishedPage(
      {required this.onBack, required this.onView, required this.onAnother});

  final VoidCallback onBack;
  final VoidCallback onView;
  final VoidCallback onAnother;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 6, 22, 16),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: IconButton(
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back_ios_new_rounded,
                size: 20, color: Color(0xFF1A1A1A)),
          ),
        ),
        const SizedBox(height: 12),
        const Center(child: _SuccessMark()),
        const SizedBox(height: 22),
        const Text(
          'Post Published\nSuccessfully!',
          textAlign: TextAlign.center,
          style: TextStyle(
              fontSize: 28,
              height: 1.15,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1B2140)),
        ),
        const SizedBox(height: 12),
        const Text(
          'Your post is now live on your shop\nprofile and visible to customers.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 15, height: 1.4, color: Color(0xFF8E95A8)),
        ),
        const SizedBox(height: 28),
        SizedBox(
          height: 54,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFFF2B3A),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: onView,
            icon:
                const Icon(Icons.remove_red_eye_outlined, color: Colors.white),
            label: const Text('View Post',
                style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: Colors.white)),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 54,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFF3F5F8),
              foregroundColor: const Color(0xFF1A1A1A),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: onAnother,
            icon: const Icon(Icons.add_circle_outline, size: 22),
            label: const Text('Add Another Post',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          ),
        ),
      ],
    );
  }
}

class _SuccessMark extends StatelessWidget {
  const _SuccessMark();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 220,
      height: 200,
      child: Stack(
        alignment: Alignment.center,
        children: [
          _Bit(
              top: 8,
              left: 104,
              color: Color(0xFFFF4B4B),
              angle: -0.4,
              width: 8,
              height: 16),
          _Bit(
              top: 28,
              right: 28,
              color: Color(0xFFFFC107),
              angle: 0.6,
              width: 8,
              height: 18),
          _Bit(
              top: 54,
              right: 8,
              color: Color(0xFF3B82F6),
              angle: 0.8,
              width: 7,
              height: 14),
          _Bit(
              top: 92,
              right: 18,
              color: Color(0xFFFF7A1A),
              angle: -0.5,
              width: 8,
              height: 14),
          _Bit(
              top: 150,
              right: 46,
              color: Color(0xFFFFC107),
              angle: 0.4,
              width: 7,
              height: 12),
          _Bit(
              top: 36,
              left: 18,
              color: Color(0xFF22C55E),
              angle: -0.8,
              width: 7,
              height: 16),
          _Bit(
              top: 70,
              left: 6,
              color: Color(0xFFFF4B4B),
              angle: 0.5,
              width: 8,
              height: 14),
          _Bit(
              top: 118,
              left: 16,
              color: Color(0xFF3B82F6),
              angle: -0.3,
              width: 7,
              height: 14),
          _Bit(
              top: 156,
              left: 48,
              color: Color(0xFFFF7A1A),
              angle: 0.7,
              width: 8,
              height: 12),
          _Bit(
              top: 18,
              left: 62,
              color: Color(0xFF22C55E),
              angle: 0.9,
              width: 6,
              height: 14),
          DecoratedBox(
            decoration:
                BoxDecoration(color: Color(0xFFE7F8EE), shape: BoxShape.circle),
            child: SizedBox(width: 148, height: 148),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF3DDE86), Color(0xFF18B35A)],
              ),
            ),
            child: SizedBox(
              width: 112,
              height: 112,
              child: Icon(Icons.check_rounded, color: Colors.white, size: 68),
            ),
          ),
        ],
      ),
    );
  }
}

class _Bit extends StatelessWidget {
  const _Bit({
    this.top,
    this.left,
    this.right,
    required this.color,
    required this.angle,
    required this.width,
    required this.height,
  });

  final double? top;
  final double? left;
  final double? right;
  final Color color;
  final double angle;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: top,
      left: left,
      right: right,
      child: Transform.rotate(
        angle: angle,
        child: DecoratedBox(
          decoration: BoxDecoration(
              color: color, borderRadius: BorderRadius.circular(2)),
          child: SizedBox(width: width, height: height),
        ),
      ),
    );
  }
}
