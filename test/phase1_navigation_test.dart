import 'package:audioperspectiva_app/app.dart';
import 'package:audioperspectiva_app/core/ads/ad_config.dart';
import 'package:audioperspectiva_app/core/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() {
    AdConfig.disableForTests = true;
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({'user_name_v1': 'Sofía'});
  });

  testWidgets(
    'renderiza HomeScreen con paleta cálida y barra flotante de 4 pestañas',
    (tester) async {
      await tester.pumpWidget(const AudioperspectivaApp());
      await tester.pumpAndSettle();

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).last);
      expect(
        scaffold.backgroundColor ??
            Theme.of(
              tester.element(find.byType(Scaffold).last),
            ).scaffoldBackgroundColor,
        AppPalette.lightCanvas,
      );

      expect(find.text('SESIÓN SUGERIDA'), findsOneWidget);
      expect(find.text('10 / 15 min hoy'), findsOneWidget);

      expect(find.text('Inicio'), findsOneWidget);
      expect(find.text('Practicar'), findsOneWidget);
      expect(find.text('Desafíos'), findsOneWidget);
      expect(find.text('Calendario'), findsOneWidget);
    },
  );

  testWidgets('navega entre las 4 pestañas de la FloatingPillNavBar', (
    tester,
  ) async {
    await tester.pumpWidget(const AudioperspectivaApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Practicar'));
    await tester.pumpAndSettle();
    expect(
      find.text('Elige un módulo para entrenar sin distracciones.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Desafíos'));
    await tester.pumpAndSettle();
    expect(find.text('Crear dictado propio'), findsOneWidget);

    await tester.tap(find.text('Calendario'));
    await tester.pumpAndSettle();
    expect(find.text('Tu constancia diaria sin presión.'), findsOneWidget);
  });

  testWidgets(
    'abre Metrónomo Espacial desde Practicar y muestra Bottom Sheet de Ajustes',
    (tester) async {
      await tester.pumpWidget(const AudioperspectivaApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Practicar'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Metrónomo'));
      await tester.pumpAndSettle();

      expect(find.text('84 BPM'), findsOneWidget);
      expect(find.byTooltip('Ajustes'), findsOneWidget);

      await tester.tap(find.byTooltip('Ajustes'));
      await tester.pumpAndSettle();

      expect(find.text('Ajustes de Metrónomo'), findsOneWidget);
      expect(find.text('6/8'), findsOneWidget);
    },
  );

  testWidgets(
    'cambia explícitamente a modo oscuro carbón cálido desde Apariencia',
    (tester) async {
      await tester.pumpWidget(const AudioperspectivaApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.palette_outlined));
      await tester.pumpAndSettle();

      expect(find.text('Apariencia y Sonido'), findsOneWidget);

      await tester.tap(find.text('Oscuro cálido (Carbón)'));
      await tester.pumpAndSettle();

      final homeContext = tester.element(find.text('SESIÓN SUGERIDA'));
      expect(
        Theme.of(homeContext).scaffoldBackgroundColor,
        AppPalette.darkCanvas,
      );
    },
  );

  testWidgets(
    'solicita el nombre al iniciar por primera vez y lo muestra en HomeScreen',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(const AudioperspectivaApp());
      await tester.pumpAndSettle();

      expect(find.text('¡Te damos la bienvenida!'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Mauro');
      await tester.tap(find.text('Comenzar'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Mauro'), findsWidgets);
    },
  );

  testWidgets(
    'muestra SplashScreen al iniciar y navega automáticamente a HomeScreen',
    (tester) async {
      await tester.pumpWidget(const AudioperspectivaApp());
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Learning Music App'), findsOneWidget);
      expect(find.text('Entrenamiento auditivo orgánico'), findsOneWidget);

      await tester.pumpAndSettle();

      expect(find.text('SESIÓN SUGERIDA'), findsOneWidget);
    },
  );
}
