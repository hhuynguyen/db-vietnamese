import 'package:material_ui/material_ui.dart';

import '../../state/journey_search_controller.dart';
import '../navigation.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/info_boxes.dart';
import '../widgets/journey_card.dart';
import '../widgets/sub_app_bar.dart';

/// Danh sách lộ trình thay thế / các chuyến kế tiếp.
class AlternativesScreen extends StatefulWidget {
  const AlternativesScreen({super.key, required this.controller, required this.nav});
  final AlternativesController controller;
  final AppNavigator nav;

  @override
  State<AlternativesScreen> createState() => _AlternativesScreenState();
}

class _AlternativesScreenState extends State<AlternativesScreen> {
  @override
  void dispose() {
    widget.controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final req = c.request;
    final t = Theme.of(context).textTheme;
    final time = TimeOfDay.fromDateTime(req.time.toLocal()).format(context);
    return Scaffold(
      appBar: const SubAppBar(title: 'Chuyến thay thế'),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: c,
          builder: (context, _) => ListView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.warnSoft,
                  borderRadius: BorderRadius.circular(Radii.card),
                  border: Border.all(color: AppColors.warnBorder.withValues(alpha: 0.35), width: 1),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.alt_route, color: AppColors.warn, size: iconSize(context, 24)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Semantics(
                            header: true,
                            child: Text(
                              req.title,
                              style: t.titleMedium?.copyWith(color: AppColors.warn, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.only(left: 32),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text.rich(
                            TextSpan(
                              children: [
                                const TextSpan(text: 'Từ: ', style: TextStyle(fontWeight: FontWeight.w700)),
                                TextSpan(text: req.from.name),
                              ],
                            ),
                            style: t.bodyMedium?.copyWith(color: AppColors.warn),
                          ),
                          const SizedBox(height: 4),
                          Text.rich(
                            TextSpan(
                              children: [
                                const TextSpan(text: 'Đến: ', style: TextStyle(fontWeight: FontWeight.w700)),
                                TextSpan(text: req.to.name),
                              ],
                            ),
                            style: t.bodyMedium?.copyWith(color: AppColors.warn),
                          ),
                          const SizedBox(height: 4),
                          Text.rich(
                            TextSpan(
                              children: [
                                const TextSpan(text: 'Khởi hành từ: ', style: TextStyle(fontWeight: FontWeight.w700)),
                                TextSpan(text: '$time trở đi'),
                              ],
                            ),
                            style: t.bodyMedium?.copyWith(color: AppColors.warn),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              if (c.loading)
                const _Loading()
              else if (c.error != null)
                MessageBox(message: c.error!, onRetry: c.load)
              else ...[
                Semantics(
                  header: true,
                  child: Text('${c.journeys.length} chuyến thay thế', style: t.headlineSmall),
                ),
                const SizedBox(height: 12),
                for (final j in c.journeys) ...[
                  JourneyCard(
                    journey: j,
                    onDetails: () => widget.nav.openDetails(
                      context,
                      j,
                      from: req.from,
                      to: req.to,
                      onJourneyUpdated: c.applyUpdatedJourney,
                    ),
                    onOtherTrains: () => widget.nav.openOtherTrains(context, j, from: req.from, to: req.to),
                    onFindAlternative: (tr) => widget.nav.openAlternative(context, j, tr, from: req.from, to: req.to),
                  ),
                  const SizedBox(height: 16),
                ],
              ],
              SourceFooter(sourceText: c.result?.sourceText, disclaimer: c.result?.disclaimer),
            ],
          ),
        ),
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 32),
    child: Column(
      children: [
        const CircularProgressIndicator(strokeWidth: 5),
        const SizedBox(height: 16),
        Text('Đang tìm chuyến thay thế…', style: Theme.of(context).textTheme.bodyLarge),
      ],
    ),
  );
}
