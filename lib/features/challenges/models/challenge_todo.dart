import 'challenge_badge.dart';

/// "3 dari 5 selesai".
class TodoProgress {
  final int done;
  final int total;

  const TodoProgress({required this.done, required this.total});

  factory TodoProgress.fromJson(Object? json) {
    if (json is! Map<String, dynamic> ||
        json['done'] is! int ||
        json['total'] is! int) {
      throw const FormatException('Incomplete TODO progress');
    }
    return TodoProgress(done: json['done'] as int, total: json['total'] as int);
  }

  int get percent => total == 0 ? 0 : done * 100 ~/ total;
  bool get isComplete => total > 0 && done >= total;
  String get label => '$done dari $total selesai';
}

/// One step of a challenge's checklist.
class ChallengeTodo {
  final int id;
  final String title;
  final bool done;

  const ChallengeTodo({
    required this.id,
    required this.title,
    required this.done,
  });

  factory ChallengeTodo.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final title = json['title'];
    if (id is! int || title is! String) {
      throw const FormatException('Incomplete TODO');
    }
    return ChallengeTodo(id: id, title: title, done: json['done'] == true);
  }

  ChallengeTodo copyWith({bool? done}) =>
      ChallengeTodo(id: id, title: title, done: done ?? this.done);
}

List<ChallengeTodo> _todos(Object? json) {
  if (json is! List) throw const FormatException('Expected a list of TODOs');
  return [
    for (final item in json)
      ChallengeTodo.fromJson(
        item is Map<String, dynamic>
            ? item
            : throw const FormatException('Expected a TODO object'),
      ),
  ];
}

/// A challenge's checklist with the signed-in user's ticks.
class TodoList {
  final bool joined;
  final bool completed;
  final List<ChallengeTodo> todos;
  final TodoProgress progress;

  const TodoList({
    required this.joined,
    required this.completed,
    required this.todos,
    required this.progress,
  });

  factory TodoList.fromJson(Map<String, dynamic> json) => TodoList(
    joined: json['joined'] == true,
    completed: json['completed'] == true,
    todos: _todos(json['todos']),
    progress: TodoProgress.fromJson(json['progress']),
  );
}

/// What the server says after a step is ticked or unticked.
class TodoTickResult {
  final ChallengeTodo todo;

  /// The first time this step was ticked; only then is it celebrated.
  final bool newlyDone;
  final TodoProgress progress;
  final bool challengeCompleted;
  final ChallengeBadge? newlyEarnedBadge;
  final List<ChallengeTodo> todos;

  const TodoTickResult({
    required this.todo,
    required this.newlyDone,
    required this.progress,
    required this.challengeCompleted,
    required this.newlyEarnedBadge,
    required this.todos,
  });

  factory TodoTickResult.fromJson(Map<String, dynamic> json) {
    final todo = json['todo'];
    if (todo is! Map<String, dynamic>) {
      throw const FormatException('Missing TODO');
    }
    final badge = json['newly_earned_badge'];
    return TodoTickResult(
      todo: ChallengeTodo.fromJson(todo),
      newlyDone: json['newly_done'] == true,
      progress: TodoProgress.fromJson(json['progress']),
      challengeCompleted: json['challenge_completed'] == true,
      newlyEarnedBadge: badge is Map<String, dynamic>
          ? ChallengeBadge.fromJson(badge)
          : null,
      todos: _todos(json['todos']),
    );
  }

  /// The first step still waiting, if any.
  ChallengeTodo? get next {
    for (final item in todos) {
      if (!item.done) return item;
    }
    return null;
  }
}

/// A joined challenge with a checklist, for the tracker.
class MyTodoChallenge {
  final String slug;
  final String title;
  final bool completed;
  final TodoProgress progress;
  final String? nextTodo;

  const MyTodoChallenge({
    required this.slug,
    required this.title,
    required this.completed,
    required this.progress,
    required this.nextTodo,
  });

  factory MyTodoChallenge.fromJson(Map<String, dynamic> json) {
    final slug = json['slug'];
    final title = json['title'];
    if (slug is! String || title is! String) {
      throw const FormatException('Incomplete challenge');
    }
    return MyTodoChallenge(
      slug: slug,
      title: title,
      completed: json['completed'] == true,
      progress: TodoProgress.fromJson(json['progress']),
      nextTodo: json['next_todo'] as String?,
    );
  }
}

/// The line under a celebration: warmer the closer you get.
String todoCheer(TodoProgress progress, {required bool completed}) {
  if (completed) {
    return 'Kamu menyelesaikan semuanya! Bumi bangga sama kamu.';
  }
  final left = progress.total - progress.done;
  if (left == 1) return 'Tinggal satu langkah lagi. Kamu pasti bisa!';
  if (progress.done == 1) return 'Langkah pertama selesai. Awal yang keren!';
  if (progress.done * 2 >= progress.total &&
      (progress.done - 1) * 2 < progress.total) {
    return 'Sudah separuh jalan, terus lanjut ya!';
  }
  return 'Mantap! Satu langkah hijau lagi tercapai.';
}
