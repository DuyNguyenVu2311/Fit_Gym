import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/network/api_client.dart';
import '../../core/ui/fit_art.dart';
import '../../core/ui/fit_art_scenes.dart';
import '../../core/ui/fit_effects.dart';
import '../../core/ui/fit_tokens.dart';
import '../../core/ui/fit_widgets.dart';
import 'nutrition_food_catalog.dart';
import 'nutrition_meal_section.dart';
import 'nutrition_models.dart';

class NutritionPage extends StatefulWidget {
  const NutritionPage({super.key, required this.apiClient});

  final ApiClient apiClient;

  @override
  State<NutritionPage> createState() => _NutritionPageState();
}

class _GoalOption {
  const _GoalOption({
    required this.code,
    required this.value,
    required this.description,
  });

  final String code;
  final String value;
  final String description;
}

class _ActivityOption {
  const _ActivityOption({
    required this.factor,
    required this.label,
    required this.detail,
  });

  final double factor;
  final String label;
  final String detail;
}

class _NutritionPageState extends State<NutritionPage> {
  static const _goalOptions = <_GoalOption>[
    _GoalOption(
      code: 'giam-can',
      value: 'Giảm cân',
      description: 'Giảm mỡ theo mức 0,5–1% cân nặng mỗi tuần',
    ),
    _GoalOption(
      code: 'tang-can',
      value: 'Tăng cân',
      description: 'Dư năng lượng 10–20% để tăng khối lượng',
    ),
    _GoalOption(
      code: 'duy-tri',
      value: 'Duy trì',
      description: 'Giữ cân nặng ổn định theo nhu cầu năng lượng ngày',
    ),
    _GoalOption(
      code: 'tang-co-giam-mo',
      value: 'Tăng cơ giảm mỡ',
      description: 'Ưu tiên lượng đạm cao và kiểm soát năng lượng',
    ),
  ];

  static const _activityOptions = <_ActivityOption>[
    _ActivityOption(
      factor: 1.2,
      label: 'Ít vận động',
      detail: 'Ngồi nhiều, ít tập luyện',
    ),
    _ActivityOption(
      factor: 1.375,
      label: 'Vận động nhẹ',
      detail: 'Tập 1–3 buổi mỗi tuần',
    ),
    _ActivityOption(
      factor: 1.55,
      label: 'Vận động vừa',
      detail: 'Tập 3–5 buổi mỗi tuần',
    ),
    _ActivityOption(
      factor: 1.725,
      label: 'Vận động nhiều',
      detail: 'Tập 6–7 buổi mỗi tuần',
    ),
    _ActivityOption(
      factor: 1.9,
      label: 'Vận động nặng',
      detail: 'Tập cường độ cao hoặc lao động thể lực',
    ),
  ];

  final TextEditingController _budgetController = TextEditingController();

  NutritionProfileModel? _profile;
  NutritionWeekModel? _week;
  List<NutritionSafetyAlertModel> _warnings = const [];
  List<NutritionPriceModel> _prices = const [];

  bool _loading = true;
  String? _loadError;
  String? _weekError;
  String? _warningsError;
  String? _pricesError;

  bool _editingProfile = false;
  bool _savingProfile = false;
  String? _saveError;

  bool _creatingWeek = false;
  String? _createWeekError;
  int? _updatingMealId;
  DateTime? _selectedDay;
  int _activeTab = 0;

  /// Daily kcal on screen last, so a new target counts up or down from it.
  num? _kcalShown;

  String _selectedGoal = 'Duy trì';
  double _selectedActivity = 1.55;
  bool _kidneyDisease = false;
  bool _pregnant = false;
  bool _breastfeeding = false;
  bool _otherCondition = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _budgetController.dispose();
    super.dispose();
  }

  bool get _hasSavedProfile {
    final p = _profile;
    return p != null && p.enabled && p.goal != null;
  }

  List<String> _activeSafetyFlags(NutritionProfileModel? profile) {
    if (profile == null) return const [];
    return [
      if (profile.kidneyDisease) 'Bệnh thận',
      if (profile.pregnant) 'Đang mang thai',
      if (profile.breastfeeding) 'Đang cho con bú',
      if (profile.otherCondition) 'Bệnh nền khác',
    ];
  }

  void _toggleProfileEditor() {
    setState(() {
      _syncFormFromProfile(_profile);
      _editingProfile = !_editingProfile;
      _saveError = null;
    });
  }

  DateTime _currentWeekStart() {
    final today = DateUtils.dateOnly(DateTime.now());
    return today.subtract(Duration(days: today.weekday - 1));
  }

  void _syncFormFromProfile(NutritionProfileModel? profile) {
    if (profile == null) return;
    if (profile.goal != null &&
        _goalOptions.any((g) => g.value == profile.goal)) {
      _selectedGoal = profile.goal!;
    }
    if (profile.activityFactor != null) {
      _selectedActivity = _nearestActivity(profile.activityFactor!);
    }
    if (profile.dailyBudgetVnd != null && profile.dailyBudgetVnd! > 0) {
      _budgetController.text = profile.dailyBudgetVnd!.round().toString();
    }
    _kidneyDisease = profile.kidneyDisease;
    _pregnant = profile.pregnant;
    _breastfeeding = profile.breastfeeding;
    _otherCondition = profile.otherCondition;
  }

  double _nearestActivity(double value) {
    var best = _activityOptions.first.factor;
    var bestDiff = (value - best).abs();
    for (final option in _activityOptions.skip(1)) {
      final diff = (value - option.factor).abs();
      if (diff < bestDiff) {
        best = option.factor;
        bestDiff = diff;
      }
    }
    return best;
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final profile = await widget.apiClient.nutritionProfile();
      if (!mounted) return;
      _syncFormFromProfile(profile);
      final hasProfile = profile.enabled && profile.goal != null;
      setState(() {
        _profile = profile;
        _editingProfile = !hasProfile;
        _saveError = null;
      });
      if (hasProfile) {
        await _loadDetails();
      }
    } on ApiException catch (error) {
      if (!mounted) return;
      if (error.statusCode == 404) {
        setState(() {
          _profile = null;
          _editingProfile = true;
          _loadError = null;
        });
      } else {
        setState(() => _loadError = error.message);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _loadError = 'Không tải được dữ liệu dinh dưỡng');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadDetails() async {
    await Future.wait<void>([_loadWeek(), _loadWarnings(), _loadPrices()]);
  }

  Future<void> _loadWeek() async {
    try {
      final week = await widget.apiClient.nutritionWeek();
      if (!mounted) return;
      setState(() {
        _week = week;
        _weekError = null;
        if (_selectedDay != null &&
            !week.meals.any((m) => DateUtils.isSameDay(m.date, _selectedDay))) {
          _selectedDay = null;
        }
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _weekError = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _weekError = 'Không tải được thực đơn tuần');
      }
    }
  }

  Future<void> _loadWarnings() async {
    try {
      final warnings = await widget.apiClient.nutritionWarnings();
      if (mounted) {
        setState(() {
          _warnings = warnings;
          _warningsError = null;
        });
      }
    } on ApiException catch (error) {
      if (mounted) setState(() => _warningsError = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _warningsError = 'Không tải được cảnh báo an toàn');
      }
    }
  }

  Future<void> _loadPrices() async {
    try {
      final prices = await widget.apiClient.nutritionPrices();
      if (mounted) {
        setState(() {
          _prices = prices;
          _pricesError = null;
        });
      }
    } on ApiException catch (error) {
      if (mounted) setState(() => _pricesError = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _pricesError = 'Không tải được danh sách giá thực phẩm');
      }
    }
  }

  Future<void> _saveProfile() async {
    if (_savingProfile) return;
    final budgetText = _budgetController.text.replaceAll(RegExp(r'[^0-9]'), '');
    final budget = double.tryParse(budgetText);
    if (budget == null || budget <= 0) {
      setState(() => _saveError = 'Nhập ngân sách mỗi ngày lớn hơn 0 đồng');
      return;
    }
    setState(() {
      _savingProfile = true;
      _saveError = null;
    });
    try {
      final saved = await widget.apiClient.saveNutritionProfile(
        NutritionProfileUpdateModel(
          goal: _selectedGoal,
          activityFactor: _selectedActivity,
          dailyBudgetVnd: budget,
          kidneyDisease: _kidneyDisease,
          pregnant: _pregnant,
          breastfeeding: _breastfeeding,
          otherCondition: _otherCondition,
        ),
      );
      if (!mounted) return;
      _syncFormFromProfile(saved);
      setState(() {
        _profile = saved;
        _editingProfile = false;
        _createWeekError = null;
      });
      await _loadDetails();
    } on ApiException catch (error) {
      if (mounted) setState(() => _saveError = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _saveError = 'Không lưu được hồ sơ dinh dưỡng');
      }
    } finally {
      if (mounted) setState(() => _savingProfile = false);
    }
  }

  Future<void> _createWeek() async {
    if (_creatingWeek || _activeSafetyFlags(_profile).isNotEmpty) return;
    setState(() {
      _creatingWeek = true;
      _createWeekError = null;
    });
    try {
      final start = _week?.start ?? _currentWeekStart();
      final created = await widget.apiClient.createNutritionWeek(start);
      if (!mounted) return;
      setState(() {
        _week = created;
        _weekError = null;
        _selectedDay = null;
      });
      await _loadWarnings();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Đã tạo thực đơn tuần mới'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } on ApiException catch (error) {
      if (mounted) setState(() => _createWeekError = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _createWeekError = 'Không tạo được thực đơn tuần');
      }
    } finally {
      if (mounted) setState(() => _creatingWeek = false);
    }
  }

  Future<void> _updateMealStatus(NutritionMealModel meal, String status) async {
    if (_updatingMealId != null) return;
    setState(() => _updatingMealId = meal.id);
    try {
      await widget.apiClient.updateNutritionMeal(
        meal.id,
        NutritionMealStatusUpdateModel(status),
      );
      if (!mounted) return;
      final currentWeek = _week;
      if (currentWeek != null) {
        setState(() {
          _week = currentWeek.copyWith(
            meals: [
              for (final item in currentWeek.meals)
                item.id == meal.id ? item.withStatus(status) : item,
            ],
          );
        });
      }
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(error.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(content: Text('Không cập nhật được trạng thái bữa')),
          );
      }
    } finally {
      if (mounted) setState(() => _updatingMealId = null);
    }
  }

  Future<void> _openPriceEditor(NutritionPriceModel item) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: FitColors.card,
      builder: (_) => _PriceEditSheet(apiClient: widget.apiClient, item: item),
    );
    if (saved == true && mounted) {
      await Future.wait<void>([_loadPrices(), _loadWeek()]);
    }
  }

  String _viewStateKey() {
    if (_loading) return 'loading';
    if (_loadError != null) return 'error';
    if (_editingProfile || !_hasSavedProfile) return 'setup';
    return 'dashboard';
  }

  @override
  Widget build(BuildContext context) {
    // The dashboard has its own band with the title; as a tab it needs no bar above.
    final dashboard = _viewStateKey() == 'dashboard';
    final pushed = Navigator.canPop(context);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            if (!dashboard || pushed)
              FitBackHeader(
                dashboard ? '' : 'Dinh dưỡng',
                trailing: !_loading && _loadError == null && _hasSavedProfile
                    ? _headerEditButton()
                    : null,
              ),
            Expanded(
              child: FitStateSwitcher(
                child: KeyedSubtree(
                  key: ValueKey(_viewStateKey()),
                  child: _buildContent(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _headerEditButton({bool onBand = false}) => Semantics(
    button: true,
    label: _editingProfile ? 'Đóng chỉnh sửa hồ sơ' : 'Sửa hồ sơ dinh dưỡng',
    excludeSemantics: true,
    onTap: _savingProfile ? null : _toggleProfileEditor,
    child: FitHapticPress(
      enabled: !_savingProfile,
      onTap: _toggleProfileEditor,
      builder: (context, pressed) => Container(
        constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
        padding: EdgeInsets.symmetric(horizontal: onBand ? 0 : 12),
        alignment: onBand ? Alignment.centerLeft : Alignment.center,
        decoration: BoxDecoration(
          color: pressed && !onBand ? FitColors.raised : Colors.transparent,
          borderRadius: BorderRadius.circular(FitRadius.control),
        ),
        child: Text(
          _editingProfile ? 'Đóng' : 'Sửa hồ sơ',
          style: FitText.caption13.copyWith(
            color: onBand ? FitColors.volt : FitColors.accent,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    ),
  );

  Widget _buildContent() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_loadError != null) {
      return FitEmptyState(
        icon: LucideIcons300.cloudOff,
        message: _loadError!,
        actionLabel: 'Thử lại',
        onAction: _load,
      );
    }
    if (_editingProfile || !_hasSavedProfile) {
      return _buildSetupView();
    }
    return _buildDashboardView();
  }

  Widget _buildSetupView() {
    final tiers = _profile?.budgetTiers ?? const <NutritionBudgetTierModel>[];
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        FitStaggerEntrance(
          index: 0,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Thiết lập dinh dưỡng', style: FitText.title22),
              const SizedBox(height: 6),
              Text(
                'Chọn mục tiêu, mức vận động, ngân sách và thông tin an toàn để tính nhu cầu ngày',
                style: FitText.body14,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        FitArt(
          balanceScene,
          value: _goalTilt,
          from: _goalTilt - 14,
          valueSeconds: 0.9,
          valueCurve: const SwingCurve(),
        ),
        const SizedBox(height: 16),
        FitStaggerEntrance(
          index: 1,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const FitSectionTitle('1. Mục tiêu'),
              for (final option in _goalOptions) ...[
                _goalChoiceTile(option),
                const SizedBox(height: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        FitStaggerEntrance(
          index: 2,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const FitSectionTitle('2. Hệ số vận động'),
              for (final option in _activityOptions) ...[
                _activityChoiceTile(option),
                const SizedBox(height: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        FitStaggerEntrance(
          index: 3,
          child: FitCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('3. Ngân sách mỗi ngày', style: FitText.section15),
                const SizedBox(height: 10),
                TextField(
                  controller: _budgetController,
                  enabled: !_savingProfile,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Số tiền mỗi ngày (đồng)',
                    hintText: 'Nhập mức chi mỗi ngày',
                  ),
                ),
                if (tiers.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Text('Gợi ý theo mức ngân sách', style: FitText.caption13),
                  const SizedBox(height: 8),
                  for (final tier in tiers) ...[
                    _budgetTierTile(tier),
                    const SizedBox(height: 8),
                  ],
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        FitStaggerEntrance(
          index: 4,
          child: FitCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('4. Câu hỏi an toàn', style: FitText.section15),
                const SizedBox(height: 4),
                Text(
                  'Khai báo đúng tình trạng sức khỏe để áp dụng ngưỡng an toàn phù hợp',
                  style: FitText.caption13,
                ),
                const SizedBox(height: 8),
                _safetySwitchRow(
                  label: 'Bệnh thận',
                  value: _kidneyDisease,
                  onChanged: (v) => setState(() => _kidneyDisease = v),
                ),
                const Divider(height: 1),
                _safetySwitchRow(
                  label: 'Đang mang thai',
                  value: _pregnant,
                  onChanged: (v) => setState(() => _pregnant = v),
                ),
                const Divider(height: 1),
                _safetySwitchRow(
                  label: 'Đang cho con bú',
                  value: _breastfeeding,
                  onChanged: (v) => setState(() => _breastfeeding = v),
                ),
                const Divider(height: 1),
                _safetySwitchRow(
                  label: 'Bệnh nền khác',
                  value: _otherCondition,
                  onChanged: (v) => setState(() => _otherCondition = v),
                ),
              ],
            ),
          ),
        ),
        if (_saveError != null) ...[
          const SizedBox(height: 14),
          _messageBanner(_saveError!, critical: true),
        ],
        const SizedBox(height: 20),
        FitButton(
          key: const Key('nutrition-save-profile'),
          label: 'Lưu hồ sơ dinh dưỡng',
          busy: _savingProfile,
          onPressed: _saveProfile,
        ),
      ],
    );
  }

  /// How far the balance leans, in degrees: eating less or more than is burned.
  double get _goalTilt => switch (_selectedGoal) {
    'Giảm cân' => -9,
    'Tăng cơ giảm mỡ' => -5, // the API sets 10% under maintenance
    'Tăng cân' => 9,
    _ => 0,
  };

  Widget _goalChoiceTile(_GoalOption option) {
    final selected = _selectedGoal == option.value;
    return Semantics(
      button: true,
      selected: selected,
      label: '${option.value}. ${option.description}',
      excludeSemantics: true,
      onTap: _savingProfile
          ? null
          : () => setState(() => _selectedGoal = option.value),
      child: FitHapticPress(
        key: Key('nutrition-goal-${option.code}'),
        enabled: !_savingProfile,
        onTap: () => setState(() => _selectedGoal = option.value),
        builder: (context, pressed) => Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: selected
                ? FitColors.accentSoft
                : pressed
                ? FitColors.raised
                : FitColors.card,
            borderRadius: BorderRadius.circular(FitRadius.card),
            border: Border.all(
              color: selected ? FitColors.accent : FitColors.line,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      option.value,
                      style: FitText.section15.copyWith(
                        color: selected ? FitColors.accent : FitColors.t1,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(option.description, style: FitText.caption13),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 20,
                color: selected ? FitColors.accent : FitColors.t3,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _activityChoiceTile(_ActivityOption option) {
    final selected = (_selectedActivity - option.factor).abs() < 0.001;
    final factorLabel = option.factor
        .toStringAsFixed(3)
        .replaceFirst(RegExp(r'\.?0+$'), '')
        .replaceAll('.', ',');
    return Semantics(
      button: true,
      selected: selected,
      label: '${option.label}, hệ số $factorLabel. ${option.detail}',
      excludeSemantics: true,
      onTap: _savingProfile
          ? null
          : () => setState(() => _selectedActivity = option.factor),
      child: FitHapticPress(
        enabled: !_savingProfile,
        onTap: () => setState(() => _selectedActivity = option.factor),
        builder: (context, pressed) => Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: selected
                ? FitColors.accentSoft
                : pressed
                ? FitColors.raised
                : FitColors.card,
            borderRadius: BorderRadius.circular(FitRadius.button),
            border: Border.all(
              color: selected ? FitColors.accent : FitColors.line,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      option.label,
                      style: FitText.body15.copyWith(
                        fontWeight: FontWeight.w500,
                        color: selected ? FitColors.accent : FitColors.t1,
                      ),
                    ),
                    Text(option.detail, style: FitText.label12),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                flex: 0,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '×$factorLabel',
                    style: FitText.number(
                      20,
                      color: selected ? FitColors.accent : FitColors.t2,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _budgetTierTile(NutritionBudgetTierModel tier) {
    final dailyText = tier.dailyMaxVnd > 0
        ? '${fitMoney(tier.dailyMinVnd)} – ${fitMoney(tier.dailyMaxVnd)}/ngày'
        : 'Từ ${fitMoney(tier.dailyMinVnd)}/ngày';
    final weeklyText = tier.weeklyMaxVnd > 0
        ? '${fitMoney(tier.weeklyMinVnd)} – ${fitMoney(tier.weeklyMaxVnd)}/tuần'
        : 'Từ ${fitMoney(tier.weeklyMinVnd)}/tuần';
    void pick() => setState(() {
      _budgetController.text = tier.dailyMinVnd.round().toString();
      _saveError = null;
    });
    return Semantics(
      button: true,
      label: '${tier.name}, $dailyText, $weeklyText',
      excludeSemantics: true,
      onTap: _savingProfile ? null : pick,
      child: FitHapticPress(
        enabled: !_savingProfile,
        onTap: pick,
        builder: (context, pressed) => Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: pressed ? FitColors.raised : FitColors.bg,
            borderRadius: BorderRadius.circular(FitRadius.control),
            border: Border.all(color: FitColors.line),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tier.name,
                      style: FitText.body15.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(dailyText, style: FitText.caption13),
                    Text(weeklyText, style: FitText.label12),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Chọn',
                style: FitText.caption13.copyWith(
                  color: FitColors.accent,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _safetySwitchRow({
    required String label,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 48),
    child: Row(
      children: [
        Expanded(child: Text(label, style: FitText.body15)),
        Switch(value: value, onChanged: _savingProfile ? null : onChanged),
      ],
    ),
  );

  Widget _buildDashboardView() {
    final profile = _profile!;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 104),
        children: [
          FitHero(
            title: 'Dinh dưỡng',
            subtitle: profile.goal == null
                ? null
                : 'Thực đơn theo mục tiêu ${profile.goal}',
            scene: foodHero,
            trailing: Navigator.canPop(context)
                ? null
                : _headerEditButton(onBand: true),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
            child: _dashboardBody(profile),
          ),
        ],
      ),
    );
  }

  Widget _dashboardBody(NutritionProfileModel profile) {
    final kcalFrom = _kcalShown;
    _kcalShown = profile.targets?.kcal;
    return Column(
      children: [
        _subTabBar(),
        const SizedBox(height: 16),
        if (_activeTab == 0)
          NutritionMealSection(
            profile: profile,
            kcalFrom: kcalFrom,
            categoryByFood: _categoryByFood,
            week: _week,
            weekError: _weekError,
            createWeekError: _createWeekError,
            creatingWeek: _creatingWeek,
            updatingMealId: _updatingMealId,
            selectedDay: _selectedDay,
            warnings: _warnings,
            warningsError: _warningsError,
            safetyFlags: _activeSafetyFlags(profile),
            onSelectDay: (day) => setState(() => _selectedDay = day),
            onCreateWeek: _createWeek,
            onRetryWeek: _loadWeek,
            onRetryWarnings: _loadWarnings,
            onEditProfile: _toggleProfileEditor,
            onUpdateMealStatus: _updateMealStatus,
            onSwapMeal: _openSwapDishSheet,
            onOpenShoppingList: _openShoppingListSheet,
          )
        else
          NutritionFoodCatalog(
            prices: _prices,
            error: _pricesError,
            onRetry: _loadPrices,
            onEditPrice: _openPriceEditor,
          ),
      ],
    );
  }

  Map<int, String> get _categoryByFood => {
    for (final p in _prices) p.foodId: p.category,
  };

  Future<void> _openSwapDishSheet(NutritionMealModel meal) async {
    final swapped = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: FitColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _SwapDishSheet(apiClient: widget.apiClient, meal: meal),
    );
    if (swapped == true && mounted) {
      await Future.wait<void>([_loadWeek(), _loadWarnings()]);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Đã đổi món thành công'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    }
  }

  Future<void> _openShoppingListSheet() async {
    final week = _week;
    if (week == null || week.dailySummaries.isEmpty) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: FitColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _WeeklyShoppingSheet(
        week: week,
        categoryByFood: _categoryByFood,
        onBought: _setFoodBought,
      ),
    );
  }

  Future<void> _setFoodBought(int foodId, bool bought) async {
    final start = _week!.start;
    await widget.apiClient.setFoodBought(start, foodId, bought);
    final week = _week;
    if (!mounted || week == null || week.start != start) return;
    setState(() {
      _week = week.copyWith(
        boughtFoodIds: bought
            ? {...week.boughtFoodIds, foodId}
            : ({...week.boughtFoodIds}..remove(foodId)),
      );
    });
  }

  Widget _subTabBar() => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: FitColors.raised,
      borderRadius: BorderRadius.circular(FitRadius.button),
      border: Border.all(color: FitColors.line),
    ),
    child: Row(
      children: [
        Expanded(
          child: _subTabPill(
            key: const Key('nutrition-tab-menu'),
            label: 'Thực đơn',
            icon: LucideIcons300.utensils,
            selected: _activeTab == 0,
            onTap: () => setState(() => _activeTab = 0),
          ),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: _subTabPill(
            key: const Key('nutrition-tab-catalog'),
            label: 'Thực phẩm & Giá',
            icon: LucideIcons300.shoppingBasket,
            selected: _activeTab == 1,
            onTap: () => setState(() => _activeTab = 1),
          ),
        ),
      ],
    ),
  );

  Widget _subTabPill({
    required Key key,
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) => Semantics(
    button: true,
    selected: selected,
    label: label,
    excludeSemantics: true,
    onTap: onTap,
    child: FitHapticPress(
      key: key,
      enabled: true,
      onTap: onTap,
      builder: (context, pressed) => Container(
        constraints: const BoxConstraints(minHeight: 42),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected
              ? FitColors.card
              : pressed
              ? FitColors.card.withValues(alpha: 0.6)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(FitRadius.control),
          border: selected ? Border.all(color: FitColors.line) : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected ? FitColors.accent : FitColors.t2,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: FitText.caption13.copyWith(
                    color: selected ? FitColors.accent : FitColors.t2,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
  Widget _messageBanner(String message, {required bool critical}) {
    final bg = critical ? FitColors.negativeSoft : FitColors.warnSoft;
    final fg = critical ? FitColors.negative : FitColors.warn;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(FitRadius.card),
        border: Border.all(color: fg.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            critical ? Icons.warning_amber_rounded : Icons.info_outline_rounded,
            size: 18,
            color: fg,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: FitText.body14.copyWith(color: FitColors.t1),
            ),
          ),
        ],
      ),
    );
  }
}

class _PriceEditSheet extends StatefulWidget {
  const _PriceEditSheet({required this.apiClient, required this.item});

  final ApiClient apiClient;
  final NutritionPriceModel item;

  @override
  State<_PriceEditSheet> createState() => _PriceEditSheetState();
}

class _PriceEditSheetState extends State<_PriceEditSheet> {
  late final TextEditingController _priceController;
  late final TextEditingController _weightController;
  bool _saving = false, _saved = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _priceController = TextEditingController(
      text: widget.item.priceVnd?.round().toString() ?? '',
    );
    _weightController = TextEditingController(
      text: widget.item.packageWeightGram?.round().toString() ?? '',
    );
  }

  @override
  void dispose() {
    _priceController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    final price = double.tryParse(
      _priceController.text.replaceAll(RegExp(r'[^0-9]'), ''),
    );
    final weight = double.tryParse(
      _weightController.text.replaceAll(RegExp(r'[^0-9]'), ''),
    );
    if (price == null || price <= 0 || weight == null || weight <= 0) {
      setState(() => _error = 'Nhập giá và khối lượng gói lớn hơn 0');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.apiClient.saveNutritionPrice(
        NutritionPriceUpdateModel(
          foodId: widget.item.foodId,
          priceVnd: price,
          packageWeightGram: weight,
        ),
      );
      if (!mounted) return;
      setState(() => _saved = true);
      await artDone(context, 0.4); // the tag turns over
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Không lưu được giá riêng, hãy thử lại');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Chi tiết & Sửa giá riêng', style: FitText.title22),
            const SizedBox(height: 4),
            Text(
              widget.item.foodName,
              style: FitText.body15.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Text(
              '100g sống: ${fitNumber(widget.item.kcalPer100g)} kcal · Đạm ${fitKg((widget.item.proteinPer100g * 10).round() / 10)}g · Tinh bột ${fitKg((widget.item.carbPer100g * 10).round() / 10)}g · Béo ${fitKg((widget.item.fatPer100g * 10).round() / 10)}g · Xơ ${fitKg((widget.item.fiberPer100g * 10).round() / 10)}g · Kali ${fitNumber(widget.item.potassiumPer100g)} mg',
              style: FitText.label12,
            ),
            if (widget.item.seller != null &&
                widget.item.seller!.trim().isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                'Nguồn tham khảo: ${widget.item.seller}',
                style: FitText.label12,
              ),
            ],
            const SizedBox(height: 16),
            ValueListenableBuilder(
              valueListenable: _priceController,
              builder: (context, typed, _) => FitArt(
                tagScene(
                  widget.item.foodName,
                  fitNumber(double.tryParse(typed.text) ?? 0),
                  foodKind(widget.item.category, widget.item.foodName),
                ),
                seconds: 1.45,
                value: _saved ? 1 : 0,
                valueSeconds: 0.4,
                valueCurve: Curves.linear,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _priceController,
              enabled: !_saving,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(labelText: 'Giá (đồng)'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _weightController,
              enabled: !_saving,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Khối lượng gói (gram)',
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: FitColors.negativeSoft,
                  borderRadius: BorderRadius.circular(FitRadius.control),
                ),
                child: Text(
                  _error!,
                  style: FitText.caption13.copyWith(color: FitColors.negative),
                ),
              ),
            ],
            const SizedBox(height: 16),
            FitButton(
              label: 'Lưu giá riêng',
              busy: _saving,
              onPressed: _submit,
            ),
            const SizedBox(height: 8),
            FitButton(
              label: 'Đóng',
              kind: FitButtonKind.ghost,
              onPressed: _saving ? null : () => Navigator.pop(context, false),
            ),
          ],
        ),
      ),
    ),
  );
}

class _SwapDishSheet extends StatefulWidget {
  const _SwapDishSheet({required this.apiClient, required this.meal});

  final ApiClient apiClient;
  final NutritionMealModel meal;

  @override
  State<_SwapDishSheet> createState() => _SwapDishSheetState();
}

class _SwapDishSheetState extends State<_SwapDishSheet> {
  List<NutritionDishOptionModel> _dishes = const [];
  bool _loading = true;
  bool _saving = false;
  bool _swapped = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await widget.apiClient.nutritionAlternativeDishes(
        widget.meal.meal,
      );
      if (mounted) setState(() => _dishes = list);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Không tải được danh sách món thay thế');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _selectDish(NutritionDishOptionModel dish) async {
    if (_saving) return;
    setState(() {
      _saving = _swapped = true;
      _error = null;
    });
    try {
      await Future.wait([
        widget.apiClient.swapNutritionMealDish(widget.meal.id, dish.dishId),
        artDone(context, 0.62), // the plates trade places meanwhile
      ]);
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Không đổi được món ăn');
    } finally {
      if (mounted) setState(() => _saving = _swapped = _error == null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final portion = widget.meal.portion;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.78,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Đổi món ăn', style: FitText.title22),
              const SizedBox(height: 4),
              Text(
                'Đang dùng: ${widget.meal.dish} (${fitKg(portion)} phần)',
                style: FitText.caption13,
              ),
              const SizedBox(height: 12),
              FitArt(
                swapScene,
                value: _swapped ? 1 : 0,
                valueSeconds: 0.62,
                valueCurve: Curves.easeInOut,
              ),
              const SizedBox(height: 12),
              if (_error != null) ...[
                Text(
                  _error!,
                  style: FitText.caption13.copyWith(color: FitColors.negative),
                ),
                const SizedBox(height: 8),
              ],
              if (_loading)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_dishes.isEmpty)
                const FitEmptyState(
                  icon: Icons.restaurant_menu_rounded,
                  message: 'Chưa có món thay thế cho bữa này',
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: _dishes.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (_, index) {
                      final dish = _dishes[index];
                      final isCurrent = dish.name == widget.meal.dish;
                      final kcal = dish.kcal * portion;
                      final protein = dish.proteinG * portion;
                      final cost = dish.costVnd * portion;
                      return Semantics(
                        button: true,
                        child: InkWell(
                          key: Key('swap-dish-${dish.dishId}'),
                          onTap: _saving || isCurrent
                              ? null
                              : () => _selectDish(dish),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        dish.name,
                                        style: FitText.body14.copyWith(
                                          color: isCurrent
                                              ? FitColors.t3
                                              : FitColors.t1,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${fitNumber(kcal)} kcal · ${fitKg((protein * 10).round() / 10)}g đạm · ${fitMoney(cost)}',
                                        style: FitText.label12,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                if (isCurrent)
                                  const FitStatusChip(
                                    'Đang chọn',
                                    tone: FitTone.off,
                                  )
                                else
                                  Text(
                                    'Chọn',
                                    style: FitText.caption13.copyWith(
                                      color: FitColors.accent,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              const SizedBox(height: 10),
              FitButton(
                label: 'Đóng',
                kind: FitButtonKind.ghost,
                onPressed: _saving ? null : () => Navigator.pop(context, false),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WeeklyShoppingSheet extends StatefulWidget {
  const _WeeklyShoppingSheet({
    required this.week,
    required this.categoryByFood,
    required this.onBought,
  });

  final NutritionWeekModel week;
  final Map<int, String> categoryByFood;
  final Future<void> Function(int foodId, bool bought) onBought;

  @override
  State<_WeeklyShoppingSheet> createState() => _WeeklyShoppingSheetState();
}

class _WeeklyShoppingSheetState extends State<_WeeklyShoppingSheet> {
  final Set<int> _checkedFoodIds = <int>{};

  /// Spot in the cart → food there. A full cart lets the new food cover an old one.
  final Map<int, int> _spots = {};
  int? _dropped;
  (int, int)? _taken;
  int _taps = 0;
  final Set<int> _saving = {};
  String? _error;

  late final Map<int, int> _kinds = {
    for (final day in widget.week.dailySummaries)
      for (final ing in day.ingredients)
        ing.foodId: foodKind(widget.categoryByFood[ing.foodId], ing.foodName),
  };

  @override
  void initState() {
    super.initState();
    widget.week.boughtFoodIds.where(_kinds.containsKey).forEach(_put);
    _dropped = null;
  }

  Future<void> _toggle(int foodId) async {
    if (!_saving.add(foodId)) return;
    final bought = !_checkedFoodIds.contains(foodId);
    setState(() {
      _error = null;
      _move(foodId, bought);
    });
    String? error;
    try {
      await widget.onBought(foodId, bought);
    } on ApiException catch (e) {
      error = e.message;
    } catch (_) {
      error = 'Không lưu được món đã mua, hãy thử lại';
    }
    _saving.remove(foodId);
    if (error == null || !mounted) return;
    setState(() {
      _error = error;
      _move(foodId, !bought);
    });
  }

  void _move(int foodId, bool bought) {
    _taps++;
    _dropped = _taken = null;
    if (bought) return _put(foodId);
    _checkedFoodIds.remove(foodId);
    final spot = _spots.entries.where((e) => e.value == foodId).firstOrNull;
    if (spot == null) return;
    _spots.remove(spot.key);
    _taken = (spot.key, _kinds[foodId]!);
  }

  void _put(int foodId) {
    _checkedFoodIds.add(foodId);
    var spot = 0;
    while (spot < cartSpots && _spots.containsKey(spot)) {
      spot++;
    }
    if (spot == cartSpots) spot = _checkedFoodIds.length % cartSpots;
    // Last in the map is drawn last, on top.
    _spots
      ..remove(spot)
      ..[spot] = foodId;
    _dropped = spot;
  }

  @override
  Widget build(BuildContext context) {
    final totalsByFood = <int, ({String name, double grams, double cost})>{};
    for (final summary in widget.week.dailySummaries) {
      for (final ing in summary.ingredients) {
        final prev = totalsByFood[ing.foodId];
        totalsByFood[ing.foodId] = (
          name: ing.foodName,
          grams: (prev?.grams ?? 0) + ing.grams,
          cost: (prev?.cost ?? 0) + ing.costVnd,
        );
      }
    }

    final grouped =
        <
          String,
          List<MapEntry<int, ({String name, double grams, double cost})>>
        >{};
    for (final entry in totalsByFood.entries) {
      final cat = widget.categoryByFood[entry.key] ?? 'Khac';
      grouped.putIfAbsent(cat, () => []).add(entry);
    }
    for (final list in grouped.values) {
      list.sort((a, b) => a.value.name.compareTo(b.value.name));
    }

    const categoryOrder = [
      'ThitCa',
      'TrungSuaDau',
      'TinhBot',
      'RauCu',
      'TraiCay',
      'ChatBeoHat',
      'Khac',
    ];
    final orderedCats = [
      for (final c in categoryOrder)
        if (grouped.containsKey(c)) c,
    ];
    final totalCost = totalsByFood.values.fold<double>(0, (s, x) => s + x.cost);
    String fmtWeight(double g) =>
        g >= 1000 ? '${fitKg((g / 100).round() / 10)} kg' : '${fitNumber(g)} g';

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.82,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Đi chợ tuần', style: FitText.title22),
                        Text(
                          '${totalsByFood.length} nguyên liệu · Dự kiến ${fitMoney(totalCost)}',
                          style: FitText.caption13,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              FitArt(
                cartScene(
                  {
                    for (final MapEntry(:key, :value) in _spots.entries)
                      key: _kinds[value]!,
                  },
                  dropped: _dropped,
                  taken: _taken,
                  arriving: _taps == 0,
                ),
                replay: _taps,
              ),
              const SizedBox(height: 8),
              Text(
                'Đã mua ${_checkedFoodIds.length} trên ${totalsByFood.length} món',
                style: FitText.caption13,
              ),
              if (_error != null)
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _error!,
                    style: FitText.caption13.copyWith(
                      color: FitColors.negative,
                    ),
                  ),
                ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final cat in orderedCats) ...[
                      Padding(
                        padding: const EdgeInsets.only(top: 10, bottom: 6),
                        child: Text(
                          NutritionFoodCatalog.categoryLabel(cat),
                          style: FitText.caption13.copyWith(
                            color: FitColors.accent,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      for (final entry in grouped[cat]!)
                        Semantics(
                          checked: _checkedFoodIds.contains(entry.key),
                          child: InkWell(
                            key: Key('shop-item-${entry.key}'),
                            onTap: () => _toggle(entry.key),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Row(
                                children: [
                                  Icon(
                                    _checkedFoodIds.contains(entry.key)
                                        ? Icons.check_box_rounded
                                        : Icons.check_box_outline_blank_rounded,
                                    size: 20,
                                    color: _checkedFoodIds.contains(entry.key)
                                        ? FitColors.positive
                                        : FitColors.t3,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      '${entry.value.name} (${fmtWeight(entry.value.grams)})',
                                      style: FitText.body14.copyWith(
                                        color:
                                            _checkedFoodIds.contains(entry.key)
                                            ? FitColors.t3
                                            : FitColors.t1,
                                        decoration:
                                            _checkedFoodIds.contains(entry.key)
                                            ? TextDecoration.lineThrough
                                            : null,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    fitMoney(entry.value.cost),
                                    style: FitText.caption13.copyWith(
                                      color: FitColors.t1,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      const Divider(height: 1),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              FitButton(
                label: 'Đóng',
                kind: FitButtonKind.ghost,
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
