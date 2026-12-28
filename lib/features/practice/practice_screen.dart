import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/exercise.dart';
import '../../core/repositories/learning_providers.dart';
import 'practice_providers.dart';
import 'practice_session_controller.dart';

class PracticeScreen extends ConsumerWidget {
  final String conceptId;

  const PracticeScreen({
    super.key,
    required this.conceptId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exercises = ref.watch(exercisesForConceptProvider(conceptId));
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Practice',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: exercises.when(
        data: (items) {
          final supported = items
              .where((item) => item.isSupportedInPractice)
              .toList(growable: false);
          if (supported.isEmpty) return const _NoPracticeAvailable();
          return _ActivePractice(conceptId: conceptId);
        },
        loading: () => Center(
          child: Semantics(
            liveRegion: true,
            child: const Text('Loading practice…'),
          ),
        ),
        error: (error, _) => _PracticeLoadError(
          onRetry: () => ref.invalidate(exercisesForConceptProvider(conceptId)),
        ),
      ),
    );
  }
}

class _ActivePractice extends ConsumerWidget {
  final String conceptId;

  const _ActivePractice({required this.conceptId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(practiceSessionControllerProvider(conceptId));
    final controller =
        ref.read(practiceSessionControllerProvider(conceptId).notifier);
    return PracticeSessionView(
      state: state,
      controller: controller,
      onDone: () => Navigator.of(context).maybePop(),
    );
  }
}

class PracticeSessionView extends StatelessWidget {
  final PracticeSessionState state;
  final PracticeSessionController controller;
  final VoidCallback onDone;
  final String doneLabel;

  const PracticeSessionView({
    super.key,
    required this.state,
    required this.controller,
    required this.onDone,
    this.doneLabel = 'Back to concept',
  });

  @override
  Widget build(BuildContext context) {
    if (state.completed) {
      return _SessionComplete(
        state: state,
        onDone: onDone,
        doneLabel: doneLabel,
      );
    }

    final exercise = state.currentExercise;
    return Column(
      children: [
        _ProgressHeader(state: state),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _ExerciseHeader(exercise: exercise),
                    const SizedBox(height: 20),
                    Text(
                      exercise.prompt,
                      style:
                          Theme.of(context).textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                height: 1.35,
                              ),
                    ),
                    const SizedBox(height: 24),
                    if (exercise.allowsMultipleSelections) ...[
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Select up to ${exercise.maximumSelections} concepts',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                          ),
                          Semantics(
                            liveRegion: true,
                            child: Text(
                              '${state.selectedChoices.length} selected',
                              style: Theme.of(context).textTheme.labelLarge,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                    ],
                    if (exercise.showsCausalStructures) ...[
                      Text(
                        'Choose the causal structure',
                        style: Theme.of(context)
                            .textTheme
                            .titleSmall
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 10),
                    ],
                    if (exercise.showsGraphCompletion &&
                        exercise.graphTemplate != null) ...[
                      _GraphCompletionPrompt(
                        template: exercise.graphTemplate!,
                        missingKind: exercise.missingGraphKind,
                      ),
                      const SizedBox(height: 14),
                    ],
                    if (exercise.requiresSelfAssessment)
                      _FreeResponseInput(
                        exercise: exercise,
                        response: state.freeResponse,
                        enabled: !state.answerRevealed,
                        onChanged: controller.updateFreeResponse,
                      )
                    else if (exercise.requiresOrdering)
                      _OrderingInteraction(
                        items: state.orderedChoices,
                        enabled: !state.answerRevealed,
                        onMove: controller.moveOrderedChoice,
                      )
                    else
                      ...state.presentedChoices.map(
                        (choice) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _AnswerChoice(
                            choice: choice,
                            selected: state.isChoiceSelected(choice),
                            answerRevealed: state.answerRevealed,
                            correct: exercise.answers.contains(choice),
                            multiple: exercise.allowsMultipleSelections,
                            supportingText: exercise.choiceDiagrams[choice],
                            enabled: !state.answerRevealed &&
                                (!exercise.allowsMultipleSelections ||
                                    state.isChoiceSelected(choice) ||
                                    state.selectedChoices.length <
                                        exercise.maximumSelections),
                            onPressed: () => exercise.allowsMultipleSelections
                                ? controller.toggleChoice(choice)
                                : controller.selectChoice(choice),
                          ),
                        ),
                      ),
                    const SizedBox(height: 14),
                    Text(
                      'How confident are you?',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: const [0.25, 0.50, 0.75, 0.95]
                          .map(
                            (confidence) => ChoiceChip(
                              label: Text('${(confidence * 100).round()}%'),
                              selected: state.confidence == confidence,
                              onSelected: state.answerRevealed
                                  ? null
                                  : (_) => controller.setConfidence(confidence),
                            ),
                          )
                          .toList(growable: false),
                    ),
                    if (state.answerRevealed) ...[
                      const SizedBox(height: 24),
                      if (exercise.requiresSelfAssessment)
                        _SelfAssessmentPanel(
                          state: state,
                          explanation: exercise.explanation,
                        )
                      else
                        _FeedbackPanel(
                          correct: state.wasCorrect!,
                          explanation: exercise.explanation,
                        ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: state.canSelfAssess ||
                      (state.currentExercise.requiresSelfAssessment &&
                          state.answerRevealed &&
                          state.wasCorrect == null)
                  ? Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: state.canSelfAssess
                                ? () => _selfAssess(
                                      context,
                                      controller,
                                      correct: false,
                                    )
                                : null,
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size.fromHeight(52),
                            ),
                            child: const Text('Not yet'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton(
                            onPressed: state.canSelfAssess
                                ? () => _selfAssess(
                                      context,
                                      controller,
                                      correct: true,
                                    )
                                : null,
                            style: FilledButton.styleFrom(
                              minimumSize: const Size.fromHeight(52),
                            ),
                            child: state.submitting
                                ? const SizedBox.square(
                                    dimension: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text('Yes, it fits'),
                          ),
                        ),
                      ],
                    )
                  : SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: state.answerRevealed
                            ? controller.next
                            : state.canSubmit
                                ? () => _submit(context, controller)
                                : null,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(52),
                        ),
                        child: state.submitting
                            ? const SizedBox.square(
                                dimension: 22,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Text(
                                state.answerRevealed
                                    ? state.currentIndex ==
                                            state.exercises.length - 1
                                        ? 'Finish session'
                                        : 'Next question'
                                    : exercise.requiresSelfAssessment
                                        ? 'Compare response'
                                        : 'Check answer',
                              ),
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _submit(
    BuildContext context,
    PracticeSessionController controller,
  ) async {
    try {
      await controller.submit();
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Your review could not be saved. Try again.'),
        ),
      );
    }
  }

  Future<void> _selfAssess(
    BuildContext context,
    PracticeSessionController controller, {
    required bool correct,
  }) async {
    try {
      await controller.selfAssess(correct: correct);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Your self-assessment could not be saved. Try again.'),
        ),
      );
    }
  }
}

class _ProgressHeader extends StatelessWidget {
  final PracticeSessionState state;

  const _ProgressHeader({required this.state});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Question ${state.currentIndex + 1} of ${state.exercises.length}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: (state.currentIndex + 1) / state.exercises.length,
                minHeight: 6,
                borderRadius: BorderRadius.circular(10),
                semanticsLabel: 'Practice progress',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExerciseHeader extends StatelessWidget {
  final Exercise exercise;

  const _ExerciseHeader({required this.exercise});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        Chip(
          avatar: const Icon(Icons.psychology_alt_outlined, size: 17),
          label: Text(_label(exercise.type.storageValue)),
        ),
        if (exercise.domains.isNotEmpty)
          Chip(
            avatar: const Icon(Icons.public_outlined, size: 17),
            label: Text(_label(exercise.domains.first)),
          ),
        Chip(label: Text('Level ${exercise.difficulty}')),
      ],
    );
  }
}

class _GraphCompletionPrompt extends StatelessWidget {
  final String template;
  final String missingKind;

  const _GraphCompletionPrompt({
    required this.template,
    required this.missingKind,
  });

  @override
  Widget build(BuildContext context) {
    final label = missingKind.replaceAll('_', ' ');
    return Semantics(
      label: 'Incomplete graph. Missing $missingKind. $template',
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Icon(Icons.account_tree_outlined),
                  Text(
                    'Complete the graph',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  Chip(label: Text('Missing $label')),
                ],
              ),
              const SizedBox(height: 18),
              Center(
                child: Text(
                  template,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        height: 1.35,
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OrderingInteraction extends StatelessWidget {
  final List<String> items;
  final bool enabled;
  final void Function(String item, int offset) onMove;

  const _OrderingInteraction({
    required this.items,
    required this.enabled,
    required this.onMove,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Arrange from first to last',
          style: Theme.of(context)
              .textTheme
              .titleSmall
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        ...items.indexed.map((entry) {
          final (index, item) = entry;
          return Card(
            key: ValueKey('ordering-$item'),
            margin: const EdgeInsets.only(bottom: 10),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 6, 8),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 17,
                    child: Text('${index + 1}'),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _label(item),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        constraints: const BoxConstraints(
                          minWidth: 44,
                          minHeight: 44,
                        ),
                        tooltip: 'Move $item up',
                        onPressed: enabled && index > 0
                            ? () => onMove(item, -1)
                            : null,
                        icon: const Icon(Icons.keyboard_arrow_up_rounded),
                      ),
                      IconButton(
                        constraints: const BoxConstraints(
                          minWidth: 44,
                          minHeight: 44,
                        ),
                        tooltip: 'Move $item down',
                        onPressed: enabled && index < items.length - 1
                            ? () => onMove(item, 1)
                            : null,
                        icon: const Icon(Icons.keyboard_arrow_down_rounded),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}

class _FreeResponseInput extends StatelessWidget {
  final Exercise exercise;
  final String response;
  final bool enabled;
  final ValueChanged<String> onChanged;

  const _FreeResponseInput({
    required this.exercise,
    required this.response,
    required this.enabled,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final generation = exercise.type == ExerciseType.generation;
    final label = generation ? 'Write your example' : 'Write your explanation';
    final hint = generation
        ? 'Describe the structure in your own words…'
        : 'Explain the mechanism in your own words…';
    return TextFormField(
      key: const Key('free-response-field'),
      initialValue: response,
      enabled: enabled,
      onChanged: onChanged,
      minLines: 4,
      maxLines: 8,
      textCapitalization: TextCapitalization.sentences,
      decoration: InputDecoration(
        labelText: label,
        alignLabelWithHint: true,
        hintText: hint,
        helperText: 'Your response stays on this device.',
        border: const OutlineInputBorder(),
      ),
    );
  }
}

class _SelfAssessmentPanel extends StatelessWidget {
  final PracticeSessionState state;
  final String explanation;

  const _SelfAssessmentPanel({
    required this.state,
    required this.explanation,
  });

  @override
  Widget build(BuildContext context) {
    final pending = state.wasCorrect == null;
    final title = pending
        ? 'Reflection guide'
        : state.wasCorrect!
            ? 'Self-assessed: matched'
            : 'Self-assessed: needs work';
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: scheme.secondaryContainer,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  pending
                      ? Icons.rule_outlined
                      : state.wasCorrect!
                          ? Icons.check_circle_outline
                          : Icons.replay_outlined,
                  color: scheme.onSecondaryContainer,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: scheme.onSecondaryContainer,
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ),
              ],
            ),
            if (pending) ...[
              const SizedBox(height: 14),
              Text(
                'Look for',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: scheme.onSecondaryContainer,
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 5),
              Text(
                explanation.isEmpty
                    ? 'Check whether your response clearly applies the concept to the prompt.'
                    : explanation,
                style: TextStyle(
                  color: scheme.onSecondaryContainer,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Did your response demonstrate the pattern?',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: scheme.onSecondaryContainer,
                      fontWeight: FontWeight.w800,
                    ),
              ),
            ] else ...[
              const SizedBox(height: 8),
              Text(
                state.wasCorrect!
                    ? 'You found the relevant structure. Keep varying the domain to strengthen transfer.'
                    : 'That honest judgment helps the scheduler revisit this concept with another angle.',
                style: TextStyle(
                  color: scheme.onSecondaryContainer,
                  height: 1.45,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AnswerChoice extends StatelessWidget {
  final String choice;
  final bool selected;
  final bool answerRevealed;
  final bool correct;
  final bool multiple;
  final String? supportingText;
  final bool enabled;
  final VoidCallback onPressed;

  const _AnswerChoice({
    required this.choice,
    required this.selected,
    required this.answerRevealed,
    required this.correct,
    required this.multiple,
    this.supportingText,
    required this.enabled,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final showCorrect = answerRevealed && correct;
    final showIncorrect = answerRevealed && selected && !correct;
    final foreground = showCorrect
        ? scheme.onPrimaryContainer
        : showIncorrect
            ? scheme.onErrorContainer
            : scheme.onSurface;
    final background = showCorrect
        ? scheme.primaryContainer
        : showIncorrect
            ? scheme.errorContainer
            : selected
                ? scheme.secondaryContainer
                : scheme.surface;
    final icon = showCorrect
        ? Icons.check_circle_outline_rounded
        : showIncorrect
            ? Icons.cancel_outlined
            : multiple
                ? selected
                    ? Icons.check_box_rounded
                    : Icons.check_box_outline_blank_rounded
                : selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_unchecked_rounded;

    return Semantics(
      selected: selected,
      button: true,
      child: OutlinedButton(
        onPressed: enabled ? onPressed : null,
        style: OutlinedButton.styleFrom(
          foregroundColor: foreground,
          backgroundColor: background,
          minimumSize: const Size.fromHeight(58),
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
        child: Row(
          children: [
            Icon(icon, color: foreground),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _label(choice),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  if (supportingText case final diagram?) ...[
                    const SizedBox(height: 5),
                    Text(
                      diagram,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                          ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeedbackPanel extends StatelessWidget {
  final bool correct;
  final String explanation;

  const _FeedbackPanel({
    required this.correct,
    required this.explanation,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final background =
        correct ? scheme.primaryContainer : scheme.errorContainer;
    final foreground =
        correct ? scheme.onPrimaryContainer : scheme.onErrorContainer;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  correct
                      ? Icons.check_circle_rounded
                      : Icons.info_outline_rounded,
                  color: foreground,
                ),
                const SizedBox(width: 8),
                Text(
                  correct ? 'Correct' : 'Not quite',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: foreground,
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ],
            ),
            if (explanation.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                explanation,
                style: TextStyle(color: foreground, height: 1.5),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SessionComplete extends StatelessWidget {
  final PracticeSessionState state;
  final VoidCallback onDone;
  final String doneLabel;

  const _SessionComplete({
    required this.state,
    required this.onDone,
    required this.doneLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            children: [
              const Icon(Icons.auto_awesome_rounded, size: 64),
              const SizedBox(height: 20),
              Text(
                'Session complete',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 12),
              Text(
                '${state.correctCount} of ${state.exercises.length} correct',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: onDone,
                child: Text(doneLabel),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NoPracticeAvailable extends StatelessWidget {
  const _NoPracticeAvailable();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(32),
        child: Text(
          'No interactive exercises are available for this concept yet.',
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

class _PracticeLoadError extends StatelessWidget {
  final VoidCallback onRetry;

  const _PracticeLoadError({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: OutlinedButton.icon(
        onPressed: onRetry,
        icon: const Icon(Icons.refresh_rounded),
        label: const Text('Try loading practice again'),
      ),
    );
  }
}

String _label(String value) {
  return value
      .split('_')
      .where((part) => part.isNotEmpty)
      .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
      .join(' ');
}
