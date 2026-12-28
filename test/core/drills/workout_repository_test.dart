import 'dart:io';

import 'package:ergo/core/database/database_service.dart';
import 'package:ergo/core/drills/claim.dart';
import 'package:ergo/core/drills/estimate.dart';
import 'package:ergo/core/drills/hold.dart';
import 'package:ergo/core/drills/round.dart';
import 'package:ergo/core/drills/rule.dart';
import 'package:ergo/core/drills/station.dart';
import 'package:ergo/core/drills/workout.dart';
import 'package:ergo/core/repositories/workout_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

DrillDraft _solve(Puzzle puzzle) {
  switch (puzzle) {
    case Estimate():
      return EstimateDraft(puzzle.exact.round().toString());
    case Hold():
      return HoldDraft(puzzle.steps.length + 1, puzzle.totals.last.toString());
    case ClaimPuzzle():
      final n = puzzle.claim.counterexample;
      return n == null
          ? const ClaimDraft(decision: ClaimDecision.always)
          : ClaimDraft(tries: [n]);
    case RulePuzzle():
      return RuleDraft(puzzle.example,
          classifying: true,
          answers: puzzle.exam([]).map(puzzle.rule.accepts).toList());
    default:
      throw StateError('Missing puzzle');
  }
}

void main() {
  setUpAll(sqfliteFfiInit);
  late DatabaseService service;
  late WorkoutRepository repo;
  late DateTime local;
  late String path;
  var seed = 0;
  Future<void> open() async {
    service = DatabaseService();
    await service.init(path: path, factory: databaseFactoryFfi);
    repo = WorkoutRepository(service, now: () => local, nextSeed: () => seed);
  }

  setUp(() async {
    local = DateTime(2026, 12, 31, 23, 59);
    seed = 0;
    final dir = await Directory.systemTemp.createTemp('abstra_workout_');
    path = '${dir.path}/ergo_main.db';
    await open();
    addTearDown(() async {
      await service.close();
      await dir.delete(recursive: true);
    });
  });

  Future<Workout> restart(Workout run) async {
    await repo.save(run);
    await service.close();
    await open();
    final restored = await repo.start(run.solo);
    expect(restored.id, run.id);
    expect(restored.position, run.position);
    expect(restored.attemptId, run.attemptId);
    expect(restored.level, run.level);
    expect(restored.seed, run.seed);
    expect(restored.puzzle.key, run.puzzle.key);
    expect(restored.draft.toJson(), run.draft.toJson());
    expect(restored.result?.passed, run.result?.passed);
    return restored;
  }

  Future<Workout> finish() async {
    var run = await repo.start();
    while (!run.finished) {
      run = await repo.commit(run.edit(_solve(run.puzzle)));
      run = await repo.advance(run);
    }
    return run;
  }

  test(
      'same workout, entries, probes and reveals survive disk reopens at every step',
      () async {
    var run = await repo.start();
    final seen = <int>[];
    for (final station in workoutOrder) {
      expect(run.puzzle.station, station);
      seen.add(run.level);
      run = await restart(run);
      switch (run.puzzle) {
        case Estimate():
          run = await restart(run.edit(const EstimateDraft('1200.0')));
        case Hold(:final steps):
          for (var i = 1; i <= steps.length + 1; i++) {
            run = await restart(run.edit(HoldDraft(i)));
          }
          run = await restart(run.edit(HoldDraft(steps.length + 1, '23')));
        case ClaimPuzzle():
          run = await restart(
              run.edit(const ClaimDraft(tries: [3, 5], entry: '12')));
        case RulePuzzle(:final rule, :final example):
          var draft = RuleDraft(example).turn(0, 19).test().turn(1, 3).test();
          run = await restart(run.edit(draft));
          run = await restart(run.edit(draft.edit(2, '5')));
          draft = (run.draft as RuleDraft).finishEdit().classify();
          run = await restart(run.edit(draft));
          final exam = (run.puzzle as RulePuzzle).exam(draft.probes);
          for (final t in exam.take(5)) {
            draft = draft.answer(rule.accepts(t));
            run = await restart(run.edit(draft));
          }
          run = run.edit(draft.answer(rule.accepts(exam.last)));
      }
      if (station != Station.rule) run = run.edit(_solve(run.puzzle));
      run = await repo.commit(run);
      expect(run.result?.passed, isTrue);
      if (!run.finished) {
        run = await restart(run);
        run = await repo.advance(run);
      }
    }
    expect(run.passes, 7);
    expect(seen, [2, 2, 4, 2, 4, 6, 2]);
    expect(run.finalLevels, {
      Station.estimate: 8,
      Station.hold: 6,
      Station.rule: 4,
      Station.claim: 4
    });
    expect((await repo.overview()).levels, run.finalLevels);
  });

  test('racing open, Commit, late drafts and Next each have one effect',
      () async {
    final opened = await Future.wait([repo.start(), repo.start()]);
    final run = opened.first;
    expect(run.id, opened.last.id);
    expect(await repo.advance(run).then((r) => r.position), 0);
    await expectLater(repo.commit(run), throwsStateError);
    final submitted = run.edit(_solve(run.puzzle));
    final both =
        await Future.wait([repo.commit(submitted), repo.commit(submitted)]);
    await repo.save(run.edit(const EstimateDraft('1')));
    expect((await repo.start()).draft.toJson(), submitted.draft.toJson());
    expect(both.last.results.length, 1);
    expect((await repo.overview()).levels[Station.estimate], 4);
    final next = await Future.wait(both.map(repo.advance));
    expect(next.first.attemptId, next.last.attemptId);
    expect((await repo.commit(submitted)).position, 1);
    expect(await service.db.query('drill_attempts'), hasLength(2));
    expect(
        await service.db
            .query('drill_attempts', where: 'graded_at IS NOT NULL'),
        hasLength(1));
  });

  test(
      'start day survives midnight. Extras change levels and count once. Gaps are neutral',
      () async {
    await repo.start();
    local = DateTime(2027, 1, 1, 0, 4);
    final first = await finish();
    expect(first.startDay, '2026-12-31');
    var status = await repo.overview();
    expect(status.streak, 1);
    expect(status.finishedToday, isFalse);
    await finish();
    status = await repo.overview();
    expect(status.streak, 2);
    expect(status.finishedToday, isTrue);
    expect(status.levels[Station.hold], 10);
    final extra = await finish();
    expect(extra.finalLevels[Station.rule], 8);
    expect((await repo.overview()).streak, 2);
    local = DateTime(2027, 1, 3);
    expect((await repo.overview()).streak, 0);
    await finish();
    expect((await repo.overview()).streak, 1);
  });

  test(
      'solo practice shares levels and preserves every other slot, with no streak',
      () async {
    final daily = await repo.start();
    for (final station in Station.values) {
      await repo.start(station);
    }
    expect((await repo.overview()).practicing, unorderedEquals(Station.values));
    final run = await repo.start(Station.hold);
    final end = await repo.commit(
        run.edit(HoldDraft((run.puzzle as Hold).steps.length + 1, '0')));
    await repo.markSlip(end, 1);
    final stored = (await service.db
            .query('drill_attempts', where: 'id=?', whereArgs: [run.attemptId]))
        .single;
    expect(
        (DrillDraft.read(run.puzzle, stored['draft'] as String) as HoldDraft)
            .slip,
        1);
    expect(end.result?.passed, isFalse);
    expect((await repo.start()).id, daily.id);
    expect((await repo.start(Station.hold)).level, 1);
    expect((await repo.overview()).streak, 0);
    for (final expected in [1, 2]) {
      final practice = await repo.start(Station.hold);
      final result = await repo.commit(practice.edit(_solve(practice.puzzle)));
      expect(result.result?.after, expected);
    }
    expect((await repo.overview()).streak, 0);
  });

  test(
      'solo practice during a break keeps the puzzle and the real final levels',
      () async {
    var run = await repo.start();
    while (run.position < 6) {
      run = await repo.advance(await repo.commit(run.edit(_solve(run.puzzle))));
    }
    final practice = await repo.start(Station.estimate);
    final extra = await repo.commit(practice.edit(_solve(practice.puzzle)));
    expect(extra.result!.after, 10);
    final resumed = await repo.start();
    expect(resumed.attemptId, run.attemptId);
    final complete = await repo.commit(resumed.edit(_solve(resumed.puzzle)));
    expect(complete.passes, 7);
    expect(complete.finalLevels, (await repo.overview()).levels);
  });

  test('mixed Estimate levels alternate methods and avoid recent puzzles',
      () async {
    for (final level in [5, 6, 9, 10]) {
      final recent = <String>[];
      EstimateKind? previous;
      for (var i = 0; i < 12; i++) {
        await service.db.update('station_levels', {'level': level},
            where: 'station=?', whereArgs: [Station.estimate.name]);
        final run = await repo.start(Station.estimate);
        final puzzle = run.puzzle as Estimate;
        expect(puzzle.kind, isNot(previous));
        expect(recent, isNot(contains(puzzle.key)));
        previous = puzzle.kind;
        recent.add(puzzle.key);
        if (recent.length > 5) recent.removeAt(0);
        await repo.commit(run.edit(_solve(puzzle)));
      }
    }
  });

  test('even a constant seed exhausts nearby claims before a repeat', () async {
    final seen = <String>[];
    for (var i = 0; i <= ClaimPuzzle.pool(1).length; i++) {
      final run = await repo.start(Station.claim);
      seen.add(run.puzzle.key);
      await repo
          .commit(run.edit(const ClaimDraft(decision: ClaimDecision.stuck)));
    }
    expect(seen.toSet(), hasLength(ClaimPuzzle.pool(1).length));
    expect(seen.last, seen.first);
  });

  test(
      'claim invalid and duplicate entries cost nothing. A break ends immediately',
      () {
    const puzzle = ClaimPuzzle(Claim.mersenne);
    for (final n in [0, 1, 4, 32, 100]) {
      final draft = ClaimDraft(entry: '$n');
      expect(draft.issue(puzzle.claim), InputIssue.outOfRange);
      expect(draft.probe(puzzle.claim).tries, isEmpty);
    }
    const repeat = ClaimDraft(entry: '3', tries: [3]);
    expect(repeat.issue(puzzle.claim), InputIssue.duplicate);
    expect(repeat.probe(puzzle.claim).tries, [3]);
    expect(repeat.grade(puzzle), isNull);
    expect(const ClaimDraft(entry: '11').probe(puzzle.claim).grade(puzzle),
        isTrue);
    expect(const ClaimDraft(decision: ClaimDecision.always).grade(puzzle),
        isFalse);
    const full = ClaimDraft(tries: [2, 3, 5, 7, 13, 17], entry: '11');
    expect(full.grade(puzzle), isNull);
    expect(full.probe(puzzle.claim), same(full));
    expect(
        const ClaimDraft(
                tries: [2, 3, 5, 7, 13, 17], decision: ClaimDecision.always)
            .grade(const ClaimPuzzle(Claim.thirty)),
        isTrue);
    expect(
        const ClaimDraft(decision: ClaimDecision.always)
            .grade(const ClaimPuzzle(Claim.thirty)),
        isTrue);
  });

  test(
      'eight tests max, one strategy nudge and no grade until classification six',
      () {
    final puzzle = RulePuzzle.generate(1, 0);
    expect(puzzle.rule, TripleRule.increasing);
    var draft = RuleDraft(puzzle.example);
    for (var i = 0; i < 9; i++) {
      draft = draft.turn(2, puzzle.example.$3 + i + 1).test();
      expect(draft.nudge(puzzle.rule), i == 2);
    }
    expect(draft.probes, hasLength(8));
    expect(draft.test().probes, hasLength(8));
    expect(
        const RuleDraft((0, 0, 0), probes: [(1, 2, 3), (3, 2, 1), (1, 4, 5)])
            .nudge(puzzle.rule),
        isFalse);
    final exam = puzzle.exam(draft.probes);
    for (final errors in [0, 1, 2]) {
      var classified = draft.classify();
      for (final (i, t) in exam.indexed) {
        expect(classified.grade(puzzle), isNull);
        classified = classified.answer(puzzle.rule.accepts(t) != (i < errors));
      }
      expect(classified.grade(puzzle), errors <= 1);
    }
  });
}
