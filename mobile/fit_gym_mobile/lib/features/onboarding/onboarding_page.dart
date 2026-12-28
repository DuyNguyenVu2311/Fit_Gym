import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/network/api_client.dart';
import '../../core/ui/body_figure.dart' hide BodyFigure;
import '../../core/ui/body_map_image.dart';
import '../../core/ui/fit_art.dart';
import '../../core/ui/fit_art_scenes.dart';
import '../../core/ui/fit_effects.dart';
import '../../core/ui/fit_tokens.dart';
import '../../core/ui/fit_widgets.dart';
import '../../core/ui/muscle_groups.dart';
import '../member/plan_preview_page.dart';
import 'onboarding_models.dart';

typedef _Choice = (String value, String label, String? sub, IconData icon);

const _choices = <String, List<_Choice>>{
  'gender': [
    ('Nam', 'Nam', null, LucideIcons300.userRound),
    ('Nữ', 'Nữ', null, LucideIcons300.userRound),
    ('Khác', 'Khác', 'Không ước tính năng lượng', LucideIcons300.userRound),
  ],
  'level': [
    (
      'Mới bắt đầu',
      'Mới bắt đầu',
      'Dưới 6 tháng tập đều',
      LucideIcons300.sprout,
    ),
    ('Trung bình', 'Trung bình', '6 tháng đến 2 năm', LucideIcons300.dumbbell),
    ('Nâng cao', 'Nâng cao', 'Trên 2 năm', LucideIcons300.trophy),
  ],
  'place': [
    (
      'PhongGym',
      'Tại phòng gym',
      'Máy tập, tạ đơn, tạ đòn, cáp',
      LucideIcons300.dumbbell,
    ),
    ('TaiNha', 'Tại nhà', 'Ít hoặc không có dụng cụ', LucideIcons300.house),
  ],
  'goal': [
    ('Giảm mỡ', 'Giảm mỡ', null, LucideIcons300.flame),
    ('Tăng cơ', 'Tăng cơ', null, LucideIcons300.dumbbell),
    ('Duy trì sức khỏe', 'Duy trì sức khỏe', null, LucideIcons300.heart),
  ],
};

const _questions = {
  'gender': ('Giới tính của bạn?', 'Dùng để ước tính năng lượng tiêu hao'),
  'birthYear': ('Bạn sinh năm nào?', 'Dùng để ước tính năng lượng tiêu hao'),
  'height': ('Bạn cao bao nhiêu?', 'Dùng để ước tính năng lượng tiêu hao'),
  'weight': ('Cân nặng hiện tại?', 'App lưu theo ngày để bạn xem thay đổi'),
  'level': ('Kinh nghiệm tập của bạn?', 'Người mới bắt đầu tập ít hiệp hơn'),
  'place': ('Bạn thường tập ở đâu?', 'Kế hoạch chỉ chọn bài phù hợp nơi tập'),
  'equipment': (
    'Bạn có dụng cụ nào?',
    'Chọn tất cả dụng cụ dùng được. Kế hoạch chỉ xếp bài phù hợp',
  ),
  'goal': (
    'Mục tiêu chính của bạn?',
    'Quyết định số hiệp, số lần và thời gian nghỉ',
  ),
  'focusGroups': (
    'Muốn cải thiện nhóm cơ nào?',
    'Chọn tối đa 3 nhóm. Kế hoạch ưu tiên các nhóm này',
  ),
  'schedule': (
    'Bạn tập được bao nhiêu?',
    'Số buổi mỗi tuần và thời lượng mỗi buổi',
  ),
  'conditions': (
    'Có điều gì cần lưu ý khi tập?',
    'Ví dụ chấn thương cũ, đau khớp. App không tự đổi bài, chỉ nhắc bạn hỏi nhân viên',
  ),
  'targetWeight': (
    'Cân nặng bạn muốn đạt?',
    'Chỉ để theo dõi, không đổi kế hoạch',
  ),
};

/// Questionnaire. firstRun: all steps, ends on the TDEE screen; otherwise
/// saves only [steps] and pops true.
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({
    super.key,
    required this.apiClient,
    this.initial,
    this.steps = allSteps,
    this.firstRun = false,
  });

  final ApiClient apiClient;
  final OnboardingProfile? initial;
  final List<String> steps;
  final bool firstRun;

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  late final Map<String, dynamic> _a = {
    for (final e in (widget.initial?.answers ?? {}).entries)
      e.key: e.value is List
          ? List<String>.of(e.value as List<String>)
          : e.value,
  };
  final _conditions = TextEditingController();
  int _i = 0;
  int _direction = 1;
  bool _saving = false;
  OnboardingProfile? _ready;

  /// Plays once a goal or a body metric is saved, just before the page closes.
  Widget? _savedArt;

  String get _step => widget.steps[_i];
  bool get _last => _i == widget.steps.length - 1;
  bool get _multi => widget.steps.length > 1;

  @override
  void initState() {
    super.initState();
    _conditions.text = _a['conditions'] as String? ?? '';
    _enter();
  }

  @override
  void dispose() {
    _conditions.dispose();
    super.dispose();
  }

  // (field, min, max, default, unit)
  (String, int, int, int, String)? get _number {
    final year = DateTime.now().year;
    return switch (_step) {
      'birthYear' => ('birthYear', year - 90, year - 14, year - 25, ''),
      'height' => ('heightCm', 120, 220, 165, 'cm'),
      'weight' => ('weightKg', 30, 200, 60, 'kg'),
      'targetWeight' => (
        'targetWeightKg',
        30,
        200,
        (_a['weightKg'] as num?)?.round() ?? 60,
        'kg',
      ),
      _ => null,
    };
  }

  void _enter() {
    // At the gym every equipment type is assumed until the member unticks it.
    if (_step == 'equipment' &&
        _a['equipment'] == null &&
        _a['place'] == 'PhongGym') {
      _a['equipment'] = equipmentLabels.keys.toList();
    }
  }

  bool get _answered => switch (_step) {
    'birthYear' ||
    'height' ||
    'weight' ||
    'targetWeight' ||
    'focusGroups' ||
    'conditions' => true,
    'schedule' => _a['daysPerWeek'] != null && _a['minutesPerSession'] != null,
    _ => _a[stepFields[_step]!.single] != null,
  };

  void _next() {
    if (!_answered) return;
    final number = _number;
    if (number != null) _a[number.$1] ??= number.$4;
    if (_step == 'conditions') _a['conditions'] = _conditions.text.trim();
    if (_step == 'focusGroups') _a['focusGroups'] ??= <String>[];
    _advance();
  }

  void _skip() {
    for (final f in stepFields[_step]!) {
      _a.remove(f);
    }
    _advance();
  }

  void _advance() {
    if (_last) {
      _save();
      return;
    }
    setState(() {
      _direction = 1;
      _i++;
      _enter();
    });
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final profile = await widget.apiClient.saveOnboarding({
        for (final s in widget.steps)
          for (final f in stepFields[s]!)
            if (_a.containsKey(f)) f: _a[f],
      });
      if (!mounted) return;
      if (widget.firstRun) {
        setState(() => _ready = profile);
        return;
      }
      final art = _artFor(profile);
      if (art != null && !MediaQuery.disableAnimationsOf(context)) {
        setState(() => _savedArt = art);
        await artDone(context, 1.4);
      }
      _close();
    } on ApiException catch (e) {
      _snack(e.message);
    } catch (_) {
      _snack('Không lưu được câu trả lời, hãy thử lại');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Closes a saved edit; the drawing may be tapped away before it ends.
  void _close() {
    if (mounted && ModalRoute.of(context)!.isCurrent) {
      Navigator.pop(context, true);
    }
  }

  Widget? _artFor(OnboardingProfile profile) {
    if (widget.steps.contains('goal')) {
      return const FitArt(aimScene, seconds: 1.4);
    }
    if (!widget.steps.any(
      const {'height', 'weight', 'targetWeight'}.contains,
    )) {
      return null;
    }
    return FitArt(
      rulerScene((profile.answers['heightCm'] as num? ?? 0).toDouble()),
      seconds: 1.4, // the height stays readable for a moment
      stripe: false,
      board: const Size(334, 212),
      child: (context, _) => const Center(
        child: BodyMapImage(fills: {}, side: BodySide.front, height: 196),
      ),
    );
  }

  Widget _savedView(Widget art) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: _close,
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          art,
          const SizedBox(height: 20),
          Semantics(
            liveRegion: true,
            child: Text(
              widget.steps.contains('goal')
                  ? 'Đã lưu mục tiêu tập'
                  : 'Đã lưu chỉ số cơ thể',
              style: FitText.title22,
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    ),
  );

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _back() {
    if (_i > 0) {
      setState(() {
        _direction = -1;
        _i--;
      });
    } else {
      Navigator.pop(context, false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: _savedArt == null && (!widget.firstRun || _ready != null),
    // Back while the saved picture plays still tells the opener to reload.
    onPopInvokedWithResult: (popped, _) {
      if (!popped && _savedArt != null) _close();
    },
    child: Scaffold(
      body: SafeArea(
        child: FitStateSwitcher(
          child: _ready != null
              ? KeyedSubtree(
                  key: const ValueKey('onboarding-ready'),
                  child: _readyView(_ready!),
                )
              : _savedArt != null
              ? KeyedSubtree(
                  key: const ValueKey('onboarding-saved'),
                  child: _savedView(_savedArt!),
                )
              : KeyedSubtree(
                  key: const ValueKey('onboarding-question'),
                  child: _question(),
                ),
        ),
      ),
    ),
  );

  Widget _question() {
    final (title, sub) = _questions[_step]!;
    final canBack = _i > 0 || !widget.firstRun;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 12, 0),
          child: Row(
            children: [
              SizedBox(
                width: 48,
                height: 48,
                child: canBack
                    ? Semantics(
                        button: true,
                        label: 'Quay lại',
                        child: IconButton(
                          tooltip: 'Quay lại',
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          onPressed: _back,
                          icon: const Icon(LucideIcons300.chevronLeft),
                        ),
                      )
                    : null,
              ),
              Expanded(
                child: Text(
                  _multi
                      ? 'Bước ${_i + 1}/${widget.steps.length}'
                      : stepTitles[_step]!,
                  textAlign: TextAlign.center,
                  style: FitText.caption13.copyWith(
                    color: FitColors.t1,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              SizedBox(
                width: 72,
                child: _multi && optionalSteps.contains(_step)
                    ? TextButton(
                        onPressed: _skip,
                        style: TextButton.styleFrom(
                          minimumSize: const Size(48, 48),
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                        ),
                        child: const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text('Bỏ qua'),
                        ),
                      )
                    : null,
              ),
            ],
          ),
        ),
        if (_multi)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Semantics(
              label: 'Tiến độ bước ${_i + 1} trên ${widget.steps.length}',
              excludeSemantics: true,
              child: Row(
                children: [
                  for (var k = 0; k < widget.steps.length; k++)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: Transform(
                          alignment: Alignment.center,
                          transform: Matrix4.skewX(-0.28),
                          child: AnimatedContainer(
                            duration: reduceMotion
                                ? Duration.zero
                                : FitMotion.enter,
                            curve: FitMotion.curve,
                            height: 6,
                            decoration: BoxDecoration(
                              color: k <= _i
                                  ? FitColors.accent
                                  : FitColors.raised,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        Expanded(
          child: AnimatedSwitcher(
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 220),
            switchInCurve: FitMotion.curve,
            switchOutCurve: FitMotion.curve,
            transitionBuilder: (child, animation) {
              if (reduceMotion) return child;
              final isIncoming = child.key == ValueKey('step-$_step');
              final beginX = isIncoming
                  ? 0.08 * _direction
                  : -0.08 * _direction;
              final offset = Tween<Offset>(
                begin: Offset(beginX, 0),
                end: Offset.zero,
              ).animate(animation);
              return FadeTransition(
                opacity: animation,
                child: SlideTransition(position: offset, child: child),
              );
            },
            child: ListView(
              key: ValueKey('step-$_step'),
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
              children: [
                Text(title, style: FitText.title28.copyWith(fontSize: 26)),
                const SizedBox(height: 8),
                Text(sub, style: FitText.body14),
                const SizedBox(height: 24),
                _input(),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: FitButton(
            label: _last ? (widget.firstRun ? 'Hoàn tất' : 'Lưu') : 'Tiếp',
            kind: FitButtonKind.dark,
            busy: _saving,
            onPressed: _answered ? _next : null,
          ),
        ),
      ],
    );
  }

  Widget _input() {
    final number = _number;
    if (number != null) return _numberInput(number);
    return switch (_step) {
      'equipment' => _equipment(),
      'focusGroups' => _focus(),
      'schedule' => _schedule(),
      'conditions' => TextField(
        controller: _conditions,
        maxLines: 4,
        maxLength: 500,
        decoration: const InputDecoration(hintText: 'Ví dụ: đau gối trái'),
      ),
      _ => Column(
        children: [
          for (final c in _choices[_step]!)
            _option(c, _a[stepFields[_step]!.single] == c.$1),
        ],
      ),
    };
  }

  Widget _option(_Choice c, bool selected) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Semantics(
        button: true,
        selected: selected,
        child: FitHapticPress(
          enabled: true,
          scale: 0.98,
          onTap: () => setState(() => _a[stepFields[_step]!.single] = c.$1),
          builder: (context, pressed) => AnimatedContainer(
            duration: reduceMotion ? Duration.zero : FitMotion.press,
            curve: FitMotion.curve,
            constraints: const BoxConstraints(minHeight: 60),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: pressed
                  ? FitColors.raised
                  : selected
                  ? FitColors.accentSoft
                  : FitColors.card,
              borderRadius: BorderRadius.circular(FitRadius.card),
              border: Border.all(
                color: selected ? FitColors.accent : FitColors.line,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: selected ? FitColors.accent : FitColors.raised,
                    borderRadius: BorderRadius.circular(FitRadius.control),
                  ),
                  child: Icon(
                    c.$4,
                    size: 20,
                    color: selected ? FitColors.onAccent : FitColors.t2,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        c.$2,
                        style: FitText.body15.copyWith(
                          fontWeight: selected
                              ? FontWeight.w500
                              : FontWeight.w400,
                        ),
                      ),
                      if (c.$3 != null) Text(c.$3!, style: FitText.caption13),
                    ],
                  ),
                ),
                if (selected)
                  const Icon(
                    LucideIcons300.check,
                    size: 20,
                    color: FitColors.accent,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _pick(
    String label,
    bool selected,
    VoidCallback? onTap, {
    Key? key,
    bool numeric = false,
  }) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      button: true,
      selected: selected,
      enabled: onTap != null,
      child: FitHapticPress(
        key: key,
        enabled: onTap != null,
        scale: 0.96,
        onTap: onTap,
        builder: (context, pressed) => AnimatedContainer(
          duration: reduceMotion ? Duration.zero : FitMotion.press,
          curve: FitMotion.curve,
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: selected
                ? (pressed ? FitColors.accentPressed : FitColors.accent)
                : pressed
                ? FitColors.raised
                : FitColors.card,
            borderRadius: BorderRadius.circular(FitRadius.button),
            border: Border.all(
              color: selected ? FitColors.accent : FitColors.line,
            ),
          ),
          child: Center(
            widthFactor: 1,
            child: Text(
              label,
              style: numeric
                  ? FitText.number(
                      20,
                      color: selected
                          ? FitColors.onAccent
                          : onTap == null
                          ? FitColors.t3
                          : FitColors.t1,
                    )
                  : FitText.body14.copyWith(
                      fontWeight: selected ? FontWeight.w500 : FontWeight.w400,
                      color: selected
                          ? FitColors.onAccent
                          : onTap == null
                          ? FitColors.t3
                          : FitColors.t1,
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _numberInput((String, int, int, int, String) n) {
    final (field, min, max, fallback, unit) = n;
    final value = ((_a[field] as num?)?.round() ?? fallback).clamp(min, max);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    void set(int v) => setState(() => _a[field] = v.clamp(min, max));
    Widget stepBtn({
      required String label,
      required IconData icon,
      required VoidCallback onPressed,
    }) => Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onPressed,
      child: Tooltip(
        message: label,
        child: FitHapticPress(
          enabled: true,
          scale: 0.94,
          onTap: onPressed,
          builder: (context, pressed) => AnimatedContainer(
            duration: reduceMotion ? Duration.zero : FitMotion.press,
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: pressed ? FitColors.line : FitColors.raised,
              borderRadius: BorderRadius.circular(FitRadius.button),
            ),
            child: Icon(icon, size: 20, color: FitColors.t1),
          ),
        ),
      ),
    );
    return FitCard(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
      child: Column(
        children: [
          Row(
            children: [
              stepBtn(
                label: 'Giảm',
                icon: LucideIcons300.minus,
                onPressed: () => set(value - 1),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '$value',
                        key: ValueKey('value-$_step'),
                        style: FitText.number(76, color: FitColors.t1),
                      ),
                      if (unit.isNotEmpty) ...[
                        const SizedBox(width: 6),
                        Text(
                          unit,
                          style: FitText.section15.copyWith(
                            color: FitColors.t2,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              stepBtn(
                label: 'Tăng',
                icon: LucideIcons300.plus,
                onPressed: () => set(value + 1),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: FitColors.accent,
              inactiveTrackColor: FitColors.raised,
              thumbColor: FitColors.accent,
              overlayColor: FitColors.accentSoft,
            ),
            child: Slider(
              value: value.toDouble(),
              min: min.toDouble(),
              max: max.toDouble(),
              divisions: max - min,
              onChanged: (v) {
                final nextVal = v.round();
                if (nextVal != value && !reduceMotion) {
                  HapticFeedback.selectionClick();
                }
                set(nextVal);
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  unit.isEmpty ? '$min' : '$min $unit',
                  style: FitText.label12,
                ),
                Text(
                  unit.isEmpty ? '$max' : '$max $unit',
                  style: FitText.label12,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _equipment() {
    final chosen = _a['equipment'] as List<String>?;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final e in equipmentLabels.entries)
              _pick(
                e.value,
                chosen?.contains(e.key) ?? false,
                () => setState(() {
                  final list = List<String>.of(chosen ?? const []);
                  list.contains(e.key) ? list.remove(e.key) : list.add(e.key);
                  // Keep the fixed code order so saved answers are stable.
                  _a['equipment'] = [
                    for (final k in equipmentLabels.keys)
                      if (list.contains(k)) k,
                  ];
                }),
              ),
          ],
        ),
        const SizedBox(height: 16),
        _pick(
          'Không có dụng cụ',
          chosen != null && chosen.isEmpty,
          () => setState(() => _a['equipment'] = <String>[]),
        ),
        const SizedBox(height: 12),
        Text(
          'Chọn "Không có dụng cụ" sẽ bỏ các lựa chọn khác',
          style: FitText.caption13,
        ),
      ],
    );
  }

  Widget _focus() {
    final chosen = (_a['focusGroups'] as List<String>?) ?? const <String>[];
    final fills = highlight({
      for (final g in chosen) ...muscleGroupsFor(g),
    }, musclePrimary);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FitCard(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Đã chọn', style: FitText.caption13),
                  Text(
                    '${chosen.length}/3',
                    style: FitText.number(
                      20,
                      color: chosen.isEmpty ? FitColors.t3 : FitColors.accent,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  BodyMapImage(fills: fills, side: BodySide.front, height: 170),
                  BodyMapImage(fills: fills, side: BodySide.back, height: 170),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final g in MuscleGroup.values)
              _pick(
                g.label,
                chosen.contains(g.label),
                !chosen.contains(g.label) && chosen.length >= 3
                    ? null
                    : () => setState(() {
                        final list = List<String>.of(chosen);
                        list.contains(g.label)
                            ? list.remove(g.label)
                            : list.add(g.label);
                        _a['focusGroups'] = list;
                      }),
              ),
          ],
        ),
      ],
    );
  }

  Widget _schedule() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      FitArt(
        targetScene,
        seconds: 1.1,
        value: ((_a['daysPerWeek'] as num?) ?? 0).toDouble(),
        valueSeconds: 0.3,
        replay: _a['daysPerWeek'],
      ),
      const SizedBox(height: 20),
      Text('Số buổi mỗi tuần', style: FitText.section15),
      const SizedBox(height: 10),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (var d = 1; d <= 7; d++)
            _pick(
              '$d',
              _a['daysPerWeek'] == d,
              () => setState(() => _a['daysPerWeek'] = d),
              key: ValueKey('days-$d'),
              numeric: true,
            ),
        ],
      ),
      const SizedBox(height: 24),
      Text('Thời lượng mỗi buổi', style: FitText.section15),
      const SizedBox(height: 10),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final m in const [30, 45, 60, 90])
            _pick(
              '$m phút',
              _a['minutesPerSession'] == m,
              () => setState(() => _a['minutesPerSession'] = m),
              key: ValueKey('minutes-$m'),
            ),
        ],
      ),
    ],
  );

  Widget _readyView(OnboardingProfile p) => ListView(
    padding: const EdgeInsets.fromLTRB(20, 32, 20, 32),
    children: [
      const FitStaggerEntrance(
        index: 0,
        child: Align(
          alignment: Alignment.centerLeft,
          child: FitCompletionBurst(
            size: 60,
            color: FitColors.accent,
            softColor: FitColors.accentSoft,
          ),
        ),
      ),
      const SizedBox(height: 16),
      FitStaggerEntrance(
        index: 1,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Hồ sơ đã sẵn sàng', style: FitText.title28),
            const SizedBox(height: 8),
            Text(
              'Bạn sửa được từng câu trong tab Tôi → Hồ sơ tập luyện',
              style: FitText.body14,
            ),
          ],
        ),
      ),
      if (p.tdee != null) ...[
        const SizedBox(height: 20),
        FitStaggerEntrance(
          index: 2,
          child: FitCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: FitColors.accentSoft,
                    borderRadius: BorderRadius.circular(FitRadius.control),
                  ),
                  child: const Icon(
                    LucideIcons300.flame,
                    size: 20,
                    color: FitColors.accent,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '${fitNumber(p.tdee!)} kcal/ngày',
                          style: FitText.number(36, color: FitColors.accent),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Năng lượng tiêu hao ước tính (công thức Mifflin-St Jeor nhân hệ số vận động theo số buổi tập). '
                        'Chỉ để tham khảo, không phải tư vấn dinh dưỡng.',
                        style: FitText.caption13,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
      const SizedBox(height: 28),
      FitStaggerEntrance(
        index: 3,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FitButton(
              label: 'Xem kế hoạch đề xuất',
              onPressed: () async {
                final nav = Navigator.of(context);
                await nav.push(
                  MaterialPageRoute<bool>(
                    builder: (_) =>
                        PlanPreviewPage(apiClient: widget.apiClient),
                  ),
                );
                nav.pop(true);
              },
            ),
            const SizedBox(height: 8),
            FitButton(
              label: 'Để sau',
              kind: FitButtonKind.ghost,
              onPressed: () => Navigator.pop(context, true),
            ),
          ],
        ),
      ),
    ],
  );
}
