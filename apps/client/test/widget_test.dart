import 'package:flutter_test/flutter_test.dart';

import 'package:droply_app/main.dart';

void main() {
  testWidgets('Droply abre a tela inicial', (tester) async {
    await tester.pumpWidget(const DroplyApp());
    await tester.pumpAndSettle();

    expect(find.text('Droply'), findsOneWidget);
    expect(find.text('Seu espaço de transferências'), findsOneWidget);
    expect(find.text('Visão geral'), findsOneWidget);
  });

  testWidgets('Navegação abre a tela de dispositivos', (tester) async {
    await tester.pumpWidget(const DroplyApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Dispositivos').last);
    await tester.pumpAndSettle();

    expect(find.text('Nenhum dispositivo encontrado'), findsOneWidget);
  });

  testWidgets('Configurações permite alternar tema', (tester) async {
    await tester.pumpWidget(const DroplyApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Configurações').last);
    await tester.pumpAndSettle();

    expect(find.text('Tema escuro'), findsOneWidget);
    expect(
      find.text('Personalize a aparência e as preferências do Droply.'),
      findsOneWidget,
    );
  });

  testWidgets('Ferramentas abre os modulos integrados', (tester) async {
    await tester.pumpWidget(const DroplyApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Ferramentas'));
    await tester.pumpAndSettle();

    expect(find.text('Ferramentas'), findsOneWidget);
    expect(find.text('Gerenciador de arquivos'), findsOneWidget);
    expect(find.text('Downloader por URL'), findsOneWidget);
    expect(find.text('Conversores'), findsOneWidget);
    expect(find.text('Compactacao e extracao'), findsOneWidget);
    expect(find.text('Gerenciador de tarefas'), findsOneWidget);

    await tester.tap(find.text('Downloader por URL'));
    await tester.pumpAndSettle();
    expect(find.text('URL HTTP/HTTPS'), findsOneWidget);
  });
}
