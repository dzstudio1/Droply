import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:droply_app/features/tasks/domain/task_manager.dart';

void main() {
  late TaskManager manager;

  setUp(() {
    manager = TaskManager();
  });

  tearDown(() async {
    await manager.dispose();
  });

  test('registra progresso e conclui tarefa', () async {
    final handle = manager.start('Copiar arquivo', (context) async {
      context.reportProgress(0.4);
      context.reportProgress(0.8);
    });

    await handle.done;

    expect(manager.tasks.single.state, TaskState.completed);
    expect(manager.tasks.single.progress, 1);
  });

  test('permite cancelar tarefa em execucao', () async {
    final gate = Completer<void>();
    final handle = manager.start('Download', (context) async {
      await gate.future;
      context.throwIfCancelled();
    });

    handle.cancel();
    gate.complete();
    await handle.done;

    expect(manager.tasks.single.state, TaskState.cancelled);
  });

  test('registra falha e propaga excecao', () async {
    final handle = manager.start('Conversao', (_) async {
      throw StateError('falha simulada de teste');
    });

    await expectLater(handle.done, throwsA(isA<StateError>()));
    expect(manager.tasks.single.state, TaskState.failed);
    expect(manager.tasks.single.error, contains('falha simulada'));
  });
}
