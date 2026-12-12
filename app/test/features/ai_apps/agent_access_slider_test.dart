import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/features/ai_apps/presentation/agent_access_slider.dart';
import 'package:schplitt_api/schplitt_api.dart';

import '../../helpers/pump_app.dart';

void main() {
  testWidgets('names the level and moves in steps', (tester) async {
    var value = AgentAccessDto.editAll;
    await tester.pumpApp(
      StatefulBuilder(
        builder: (context, setState) => Scaffold(
          body: AgentAccessSlider(
            title: 'KI',
            hint: 'Hinweis',
            value: value,
            onChanged: (level) => setState(() => value = level),
          ),
        ),
      ),
    );
    // The level above the slider, and the end at its right.
    expect(find.text('Auch Einträge anderer ändern'), findsNWidgets(2));

    // The left end is "nothing".
    await tester.tapAt(
      tester.getTopLeft(find.byType(Slider)) + const Offset(30, 24),
    );
    await tester.pumpAndSettle();
    expect(value, AgentAccessDto.none);
    expect(find.text('Nichts'), findsNWidgets(2));
  });

  testWidgets('is read-only without onChanged', (tester) async {
    await tester.pumpApp(
      const Scaffold(
        body: AgentAccessSlider(
          title: 'KI',
          hint: 'Hinweis',
          value: AgentAccessDto.read,
          onChanged: null,
        ),
      ),
    );
    expect(find.text('Nur lesen'), findsOneWidget);
    expect(tester.widget<Slider>(find.byType(Slider)).onChanged, isNull);
  });
}
