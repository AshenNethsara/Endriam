import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/endriam_theme.dart';
import '../../core/widgets/endriam_icons.dart';
import '../../state/app_providers.dart';

class PatternsScreen extends ConsumerStatefulWidget {
  const PatternsScreen({super.key});

  @override
  ConsumerState<PatternsScreen> createState() => _PatternsScreenState();
}

class _PatternsScreenState extends ConsumerState<PatternsScreen> {
  int _selectedHour = 22;

  void _updateHourFromOffset(Offset localPos, double size) {
    final dx = localPos.dx - size / 2;
    final dy = localPos.dy - size / 2;
    var ang = atan2(dy, dx) + pi / 2;
    if (ang < 0) ang += 2 * pi;
    final hr = ((ang / (2 * pi)) * 24).floor() % 24;
    if (hr != _selectedHour) {
      setState(() => _selectedHour = hr);
    }
  }

  void _showIfThenDialog() {
    final ec = context.ec;
    final ifCtrl = TextEditingController();
    final thenCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ec.surface,
        title: Text('Add If-Then Counter-Move',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: ec.textPrimary)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: ifCtrl,
              decoration: InputDecoration(
                labelText: 'IF (Trigger / High-Risk Moment)',
                hintText: 'e.g., 21:30+ Fatigue / Boredom',
                filled: true,
                fillColor: ec.bg,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: thenCtrl,
              decoration: InputDecoration(
                labelText: 'THEN (Immediate Counter-Action)',
                hintText: 'e.g., Place phone on desk & read 5 pages',
                filled: true,
                fillColor: ec.bg,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
          FilledButton(
            onPressed: () async {
              if (ifCtrl.text.trim().isEmpty || thenCtrl.text.trim().isEmpty) return;
              await ref.read(endriamProvider.notifier).saveIfThenRule(
                    ifTrigger: ifCtrl.text.trim(),
                    thenAction: thenCtrl.text.trim(),
                  );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save Rule'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ec = context.ec;
    final data = ref.watch(endriamProvider);

    final curRisk = data.riskByHour[_selectedHour];
    final riskColor = curRisk >= 7 ? ec.redTask : (curRisk >= 4 ? ec.warn : ec.accent);


    return ListView(
      key: const PageStorageKey('patterns_list'),
      physics: const ClampingScrollPhysics(),
      cacheExtent: 600,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
      children: [
        // 1. 24-HOUR RISK RADAR CARD (Direct Touch + Live Risk Adjust)
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: ec.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: ec.border),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('24-Hour Risk Radar',
                            style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: ec.textPrimary)),
                        const SizedBox(height: 2),
                        Text('Drag dial directly to inspect & adjust',
                            style: TextStyle(fontSize: 10.5, color: ec.textMuted)),
                      ],
                    ),
                  ),
                  InkWell(
                    key: const Key('btn_log_slip'),
                    borderRadius: BorderRadius.circular(11),
                    onTap: () async {
                      final hr = DateTime.now().hour;
                      setState(() => _selectedHour = hr);
                      final msg = await ref.read(endriamProvider.notifier).logSlip(hourOfDay: hr);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(SnackBar(content: Text(msg)));
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(
                        color: ec.redTask.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          EndriamIcon(LucideGlyph.bellAlert, size: 14, color: ec.redTask),
                          const SizedBox(width: 5),
                          Text('Log Slip',
                              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: ec.redTask)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Selected Hour', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: ec.textMuted)),
                  Container(
                    key: const Key('radar_live_pill'),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: riskColor.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      '${_selectedHour.toString().padLeft(2, '0')}:00 • $curRisk/10 Risk',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: riskColor),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              GestureDetector(
                onPanDown: (d) => _updateHourFromOffset(d.localPosition, 224),
                onPanUpdate: (d) => _updateHourFromOffset(d.localPosition, 224),
                onTapDown: (d) => _updateHourFromOffset(d.localPosition, 224),
                child: SizedBox(
                  width: 224,
                  height: 224,
                  child: CustomPaint(
                    painter: _RadialRiskPainter(
                      riskByHour: data.riskByHour,
                      selectedHour: _selectedHour,
                      ec: ec,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      key: const Key('btn_risk_minus'),
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => ref.read(endriamProvider.notifier).adjustHourRisk(_selectedHour, -1),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: ec.surfaceSoft,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: ec.border),
                        ),
                        alignment: Alignment.center,
                        child: Text('Risk −',
                            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: ec.textPrimary)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: InkWell(
                      key: const Key('btn_risk_plus'),
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => ref.read(endriamProvider.notifier).adjustHourRisk(_selectedHour, 1),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: ec.accentSoft,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: ec.accent),
                        ),
                        alignment: Alignment.center,
                        child: Text('Risk +',
                            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: ec.accent)),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 2. IF-THEN COUNTER-MOVES
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: ec.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: ec.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('If-Then Counter-Moves',
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: ec.textPrimary)),
                  InkWell(
                    key: const Key('btn_add_ifthen'),
                    borderRadius: BorderRadius.circular(9),
                    onTap: _showIfThenDialog,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                      decoration: BoxDecoration(color: ec.accentSoft, borderRadius: BorderRadius.circular(9)),
                      child: Text('+ Add', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: ec.accent)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (data.ifThenRules.isEmpty)
                Text('Pre-plan your counter-move for high-risk moments.',
                    style: TextStyle(fontSize: 11.5, color: ec.textMuted))
              else
                ...data.ifThenRules.map((r) => Container(
                      margin: const EdgeInsets.only(bottom: 7),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: ec.surfaceSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('IF: ${r.ifTrigger}',
                                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: ec.warn)),
                                const SizedBox(height: 2),
                                Text('THEN: ${r.thenAction}',
                                    style: TextStyle(fontSize: 11.5, color: ec.textMuted)),
                              ],
                            ),
                          ),
                          InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: () => ref.read(endriamProvider.notifier).deleteIfThenRule(r.id),
                            child: Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: ec.redTask.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              alignment: Alignment.center,
                              child: EndriamIcon(LucideGlyph.trash, size: 13, color: ec.redTask),
                            ),
                          ),
                        ],
                      ),
                    )),
            ],
          ),
        ),
      ],
    );
  }

}

class _RadialRiskPainter extends CustomPainter {
  final List<int> riskByHour;
  final int selectedHour;
  final EndriamColors ec;

  _RadialRiskPainter({
    required this.riskByHour,
    required this.selectedHour,
    required this.ec,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final c = Offset(cx, cy);
    const innerR = 34.0;
    const maxR = 82.0;
    const rimR = maxR + 8.0;
    const lblR = 104.0;

    // Guide rings
    final ringPaint = Paint()
      ..color = ec.border
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    for (final f in const [0.33, 0.66, 1.0]) {
      canvas.drawCircle(c, innerR + (maxR - innerR) * f, ringPaint);
    }

    // 24 Hour Sectors
    for (var h = 0; h < 24; h++) {
      final risk = riskByHour[h];
      final a0 = ((h - 6) / 24) * 2 * pi;
      final sweep = (2 * pi / 24) - 0.04;
      final isSel = h == selectedHour;
      final r = innerR + (maxR - innerR) * max(0.16, risk / 10.0) + (isSel ? 5.0 : 0.0);
      final col = risk >= 7 ? ec.redTask : (risk >= 4 ? ec.warn : ec.accent);
      final p = Path()
        ..arcTo(Rect.fromCircle(center: c, radius: r), a0, sweep, false)
        ..arcTo(Rect.fromCircle(center: c, radius: innerR), a0 + sweep, -sweep, false)
        ..close();
      canvas.drawPath(
        p,
        Paint()..color = col.withValues(alpha: isSel ? 1.0 : (risk > 0 ? 0.56 : 0.22)),
      );
    }

    // Cardinal Hour Labels (00, 06, 12, 18) using bundled PlusJakartaSans
    void drawLabel(String text, Offset pos, {double fontSize = 10, Color? color, FontWeight weight = FontWeight.w700}) {
      final tp = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            fontFamily: 'PlusJakartaSans',
            fontSize: fontSize,
            fontWeight: weight,
            color: color ?? ec.textMuted,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(pos.dx - tp.width / 2, pos.dy - tp.height / 2));
    }

    drawLabel('00', Offset(cx, cy - lblR));
    drawLabel('06', Offset(cx + lblR, cy));
    drawLabel('12', Offset(cx, cy + lblR));
    drawLabel('18', Offset(cx - lblR, cy));

    // Active Needle + Knob
    final selRisk = riskByHour[selectedHour];
    final selCol = selRisk >= 7 ? ec.redTask : (selRisk >= 4 ? ec.warn : ec.accent);
    final sweepAngle = (((selectedHour + 0.5) / 24) * 2 * pi) - pi / 2;
    final kx = cx + cos(sweepAngle) * rimR;
    final ky = cy + sin(sweepAngle) * rimR;
    canvas.drawLine(
      Offset(cx + cos(sweepAngle) * innerR, cy + sin(sweepAngle) * innerR),
      Offset(kx, ky),
      Paint()
        ..color = selCol
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(Offset(kx, ky), 10, Paint()..color = selCol.withValues(alpha: 0.22));
    canvas.drawCircle(Offset(kx, ky), 6.2, Paint()..color = selCol);
    canvas.drawCircle(
      Offset(kx, ky),
      6.2,
      Paint()
        ..color = ec.bg
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );

    // Center Hub
    canvas.drawCircle(c, innerR - 3, Paint()..color = ec.surface);
    canvas.drawCircle(c, innerR - 3, ringPaint);
    drawLabel('${selectedHour.toString().padLeft(2, '0')}:00', Offset(cx, cy - 6),
        fontSize: 12.5, color: ec.textPrimary, weight: FontWeight.w800);
    drawLabel('Risk $selRisk/10', Offset(cx, cy + 8), fontSize: 9.5, color: selCol, weight: FontWeight.w700);
  }

  @override
  bool shouldRepaint(covariant _RadialRiskPainter old) =>
      old.selectedHour != selectedHour || old.riskByHour != riskByHour;
}
