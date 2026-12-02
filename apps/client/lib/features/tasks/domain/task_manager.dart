import 'dart:async';

enum TaskState { running, completed, failed, cancelled }

class TaskSnapshot {
  final String id;
  final String label;
  final TaskState state;
  final double progress;
  final String? error;
  final DateTime startedAt;
  final DateTime? finishedAt;

  const TaskSnapshot({
    required this.id,
    required this.label,
    required this.state,
    required this.progress,
    required this.startedAt,
    this.error,
    this.finishedAt,
  });
}

class TaskCancelledException implements Exception {
  const TaskCancelledException();
}

class TaskContext {
  bool _cancelled = false;
  final void Function(double progress) _onProgress;

  TaskContext(this._onProgress);

  bool get isCancelled => _cancelled;
  void cancel() => _cancelled = true;

  void reportProgress(double value) {
    _onProgress(value.clamp(0.0, 1.0).toDouble());
  }

  void throwIfCancelled() {
    if (_cancelled) throw const TaskCancelledException();
  }
}

class TaskHandle {
  final String id;
  final Future<void> done;
  final TaskContext _context;

  const TaskHandle(this.id, this.done, this._context);

  void cancel() => _context.cancel();
}

class TaskManager {
  final Map<String, TaskSnapshot> _tasks = {};
  final StreamController<TaskSnapshot> _updates =
      StreamController<TaskSnapshot>.broadcast();
  int _sequence = 0;

  Stream<TaskSnapshot> get updates => _updates.stream;
  List<TaskSnapshot> get tasks => List.unmodifiable(_tasks.values);

  TaskHandle start(
    String label,
    Future<void> Function(TaskContext context) action,
  ) {
    _sequence++;
    final id = 'droply-task-$_sequence';
    final startedAt = DateTime.now();
    late TaskContext context;

    void publish(TaskSnapshot snapshot) {
      _tasks[id] = snapshot;
      if (!_updates.isClosed) _updates.add(snapshot);
    }

    context = TaskContext((progress) {
      final current = _tasks[id];
      if (current == null || current.state != TaskState.running) return;
      publish(
        TaskSnapshot(
          id: id,
          label: label,
          state: TaskState.running,
          progress: progress,
          startedAt: startedAt,
        ),
      );
    });

    publish(
      TaskSnapshot(
        id: id,
        label: label,
        state: TaskState.running,
        progress: 0,
        startedAt: startedAt,
      ),
    );

    final done = _execute(
      id: id,
      label: label,
      startedAt: startedAt,
      context: context,
      action: action,
      publish: publish,
    );
    return TaskHandle(id, done, context);
  }

  Future<void> _execute({
    required String id,
    required String label,
    required DateTime startedAt,
    required TaskContext context,
    required Future<void> Function(TaskContext) action,
    required void Function(TaskSnapshot) publish,
  }) async {
    try {
      context.throwIfCancelled();
      await action(context);
      context.throwIfCancelled();
      publish(
        TaskSnapshot(
          id: id,
          label: label,
          state: TaskState.completed,
          progress: 1,
          startedAt: startedAt,
          finishedAt: DateTime.now(),
        ),
      );
    } on TaskCancelledException {
      publish(
        TaskSnapshot(
          id: id,
          label: label,
          state: TaskState.cancelled,
          progress: _tasks[id]?.progress ?? 0,
          startedAt: startedAt,
          finishedAt: DateTime.now(),
        ),
      );
    } catch (error) {
      publish(
        TaskSnapshot(
          id: id,
          label: label,
          state: TaskState.failed,
          progress: _tasks[id]?.progress ?? 0,
          error: error.toString(),
          startedAt: startedAt,
          finishedAt: DateTime.now(),
        ),
      );
      rethrow;
    }
  }

  Future<void> dispose() => _updates.close();
}
