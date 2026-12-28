import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

// Phase 4 removes these legacy screens from navigation. Match whole directories
// so a new feature such as quiz_review cannot inherit an exemption.
bool _excluded(String path) => const [
      'lib/l10n/generated/',
      'lib/features/quiz/',
      'lib/features/storefront/',
      'lib/features/history/',
      'lib/features/home/',
      'lib/features/category/',
    ].any(path.startsWith);

/// Check the whole widget file, including constants and message helpers.
/// Exempt technical arguments by their syntax, never by the text of a message.
class _TextVisitor extends RecursiveAstVisitor<void> {
  final offsets = <int>[];

  @override
  void visitSimpleStringLiteral(SimpleStringLiteral node) {
    _check(node, node.value);
  }

  @override
  void visitStringInterpolation(StringInterpolation node) {
    _check(
        node,
        node.elements
            .whereType<InterpolationString>()
            .map((part) => part.value)
            .join());
    super.visitStringInterpolation(node);
  }

  void _check(StringLiteral node, String text) {
    if (node.thisOrAncestorOfType<Directive>() != null ||
        !RegExp(r'\p{L}', unicode: true).hasMatch(text)) {
      return;
    }
    for (AstNode? parent = node.parent;
        parent != null;
        parent = parent.parent) {
      if (parent is NamedExpression) {
        if (const {'fontFamily', 'pathParameters', 'id', 'url'}
            .contains(parent.name.label.name)) {
          return;
        }
        break;
      }
      if (parent is ArgumentList) {
        final name = switch (parent.parent) {
          InstanceCreationExpression call =>
            call.constructorName.type.name2.lexeme,
          MethodInvocation call => call.methodName.name,
          _ => null,
        };
        if (const {
          'Key',
          'ValueKey',
          'GlobalKey',
          'goNamed',
          'pushNamed',
          'getBool',
          'setBool',
          'debugPrint',
          'startsWith',
        }.contains(name)) {
          return;
        }
        break;
      }
      if (parent is VariableDeclaration && text.startsWith('https://')) return;
    }
    offsets.add(node.offset);
  }
}

List<String> _violations(String source, String path) {
  if (_excluded(path)) return [];
  // Also catch helpers that return concrete widgets or spans outside a class.
  if (!RegExp(
          r'\b(?:\w*Widget|Text|TextSpan|Semantics|Tooltip|InputDecoration|SnackBar|AppBar|IconButton|TextField|ListTile|NavigationDestination)\b')
      .hasMatch(source)) {
    return [];
  }
  final parsed = parseString(content: source, path: path);
  final visitor = _TextVisitor();
  parsed.unit.accept(visitor);
  return [
    for (final offset in visitor.offsets)
      '$path:${parsed.lineInfo.getLocation(offset)}',
  ];
}

void main() {
  test('widget messages must use the localization catalog', () {
    final violations = <String>[];
    for (final file
        in Directory('lib').listSync(recursive: true).whereType<File>()) {
      if (!file.path.endsWith('.dart')) continue;
      final path = p.posix.joinAll(p.split(file.path));
      violations.addAll(_violations(file.readAsStringSync(), path));
    }
    expect(violations, isEmpty,
        reason: 'Move these user-facing strings to both ARB files.');
  });

  test(
      'the guard catches indirect, multiline, interpolated and accessible text',
      () {
    const sample = r"""
      const caption = 'Save';
      Widget build() => Column(children: [
        const Text('OK'),
        Text('Step $index'),
        Text(ready ? 'Sí' : caption),
        Tooltip(
          message: 'More',
          child: Semantics(label: 'Help', child: Text(caption))),
        Text.rich(TextSpan(text: '¿Qué sigue?')),
        TextField(decoration: const InputDecoration(hintText: 'Name')),
      ]);
    """;
    expect(
        _violations(sample, 'lib/features/quiz_review/new.dart'), hasLength(8));
    expect(_violations(sample, 'lib/features/quiz/old.dart'), isEmpty);
  });

  test('localized widgets may still have keys, routes and preference IDs', () {
    const sample = r"""
      import 'package:flutter/material.dart';
      Widget build() => TextButton(
        key: const Key('test-id'),
        onPressed: () => context.pushNamed('example'),
        child: Text(context.l10n.settings),
      );
    """;
    expect(_violations(sample, 'lib/next.dart'), isEmpty);
  });
}
