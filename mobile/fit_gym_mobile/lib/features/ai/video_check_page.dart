import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/ui/fit_tokens.dart';
import '../../core/ui/fit_widgets.dart';
import 'form_questions.dart';
import 'squat_analyzer.dart';

typedef CheckAnswers = ({String? pain, String? tired});

/// Shows the progress of [analyze]; with [ask], the two questions fill the wait.
/// Pops the analysis and the answers, or null when the member leaves.
class VideoCheckPage extends StatefulWidget {
  const VideoCheckPage({super.key, required this.analyze, this.ask = true});

  final Future<SquatAnalysis> Function(
    void Function(double) onProgress,
    bool Function() cancelled,
  )
  analyze;
  final bool ask;

  @override
  State<VideoCheckPage> createState() => _VideoCheckPageState();
}

class _VideoCheckPageState extends State<VideoCheckPage> {
  SquatAnalysis? _result;
  String? _error;
  double _progress = 0;
  String? _pain, _tired;

  @override
  void initState() {
    super.initState();
    unawaited(_run());
  }

  Future<void> _run() async {
    try {
      final result = await widget.analyze((p) {
        // One rebuild per percent, not per frame.
        if (mounted && p - _progress >= 0.01) setState(() => _progress = p);
      }, () => !mounted);
      if (!mounted) return;
      if (!widget.ask) return _close(result);
      setState(() => _result = result);
    } on FormatException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Không đọc được video này. Hãy chọn video MP4 khác hoặc quay lại.',
        );
      }
    }
  }

  void _close(SquatAnalysis result) =>
      Navigator.pop<(SquatAnalysis, CheckAnswers)>(context, (
        result,
        (pain: _pain, tired: _tired),
      ));

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Column(
        children: [
          const FitBackHeader('Phân tích clip'),
          Expanded(
            child: _error != null
                ? FitEmptyState(
                    icon: LucideIcons300.circleAlert,
                    message: _error!,
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                    children: [
                      Text(
                        _result == null
                            ? 'Đang phân tích ${(_progress * 100).round()}%'
                            : 'Đã phân tích xong',
                        style: FitText.section15,
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(FitRadius.pill),
                        child: LinearProgressIndicator(
                          value: _result == null ? _progress : 1,
                          minHeight: 6,
                          color: FitColors.accent,
                          backgroundColor: FitColors.raised,
                          semanticsLabel: 'Tiến độ phân tích',
                        ),
                      ),
                      if (widget.ask) ...[
                        const SizedBox(height: 24),
                        _question(
                          'Bạn có thấy đau ở đâu không?',
                          painAreas,
                          _pain,
                          (v) => _pain = v,
                          painHint(_pain),
                        ),
                        const SizedBox(height: 20),
                        _question(
                          'Bạn mỏi nhất ở đâu?',
                          tiredAreas,
                          _tired,
                          (v) => _tired = v,
                          tiredHint(_tired),
                        ),
                        const SizedBox(height: 24),
                        FitButton(
                          label: _pain == null && _tired == null
                              ? 'Bỏ qua và xem kết quả'
                              : 'Xem kết quả',
                          onPressed: _result == null
                              ? null
                              : () => _close(_result!),
                        ),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    ),
  );

  Widget _question(
    String title,
    List<String> options,
    String? value,
    void Function(String?) set,
    String? hint,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: FitText.section15),
      const SizedBox(height: 10),
      Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          for (final o in options)
            ChoiceChip(
              label: Text(o),
              selected: value == o,
              showCheckmark: false,
              materialTapTargetSize: MaterialTapTargetSize.padded,
              labelStyle: FitText.caption13.copyWith(
                color: value == o ? FitColors.onAccent : FitColors.t1,
              ),
              selectedColor: FitColors.accent,
              backgroundColor: FitColors.raised,
              side: BorderSide.none,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(FitRadius.pill),
              ),
              onSelected: (on) => setState(() => set(on ? o : null)),
            ),
        ],
      ),
      if (hint != null) ...[
        const SizedBox(height: 6),
        Text(hint, style: FitText.caption13),
      ],
    ],
  );
}
