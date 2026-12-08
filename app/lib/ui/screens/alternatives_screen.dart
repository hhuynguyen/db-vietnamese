import 'package:material_ui/material_ui.dart';

import '../../state/journey_search_controller.dart';
import '../navigation.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/info_boxes.dart';
import '../widgets/journey_card.dart';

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
      appBar: AppBar(
        toolbarHeight: 72,
        backgroundColor: AppColors.background,
        leading: IconButton(
          iconSize: 30,
          tooltip: 'Quay lại',
          constraints: const BoxConstraints(minWidth: Touch.primary, minHeight: Touch.primary),
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text('Chuyến thay thế', style: t.headlineSmall),
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: c,
          builder: (context, _) => ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              Semantics(header: true, child: Text(req.title, style: t.titleLarge)),
              const SizedBox(height: 6),
              Text(
                'Từ ${req.from.name}\nĐến ${req.to.name}\nKhởi hành từ $time trở đi',
                style: t.bodyLarge?.copyWith(color: AppColors.inkMuted),
              ),
              const SizedBox(height: 16),
              if (c.loading)
                const _Loading()
              else if (c.error != null)
                MessageBox(message: c.error!, onRetry: c.load)
              else
                for (final j in c.journeys) ...[
                  JourneyCard(
                    journey: j,
                    onDetails: () => widget.nav.openDetails(context, j, from: req.from, to: req.to),
                    onOtherTrains: () => widget.nav.openOtherTrains(context, j, from: req.from, to: req.to),
                    onFindAlternative: (tr) => widget.nav.openAlternative(context, j, tr, from: req.from, to: req.to),
                  ),
                  const SizedBox(height: 16),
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
