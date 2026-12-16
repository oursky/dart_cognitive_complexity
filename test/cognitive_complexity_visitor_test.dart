import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:dart_cognitive_complexity/src/cognitive_complexity_visitor.dart';

import 'package:test/test.dart';

CognitiveComplexityVisitor visitSource(String source) {
  ParseStringResult result = parseString(content: source);
  CompilationUnit unit = result.unit;
  final visitor = CognitiveComplexityVisitor(threshold: 0);
  unit.accept(visitor);
  return visitor;
}

List<ComplexityIssue> parseSource(String source) => visitSource(source).issues;

/// Code that has, or could have, left nesting behind for the code after it.
/// Each entry is a whole file on its own.
///
/// In 2.0.1, a closure in a `?:` branch inside two or more functions left
/// one nesting level behind.
const nestingProneCode = {
  'a closure in a ?: branch, inside one function': '''
    void f(bool a) {
      take(a ? () { if (a) {} } : null);
    }
    ''',
  'a closure in the then branch of ?:, inside three functions': '''
    void f(bool a) {
      take(() {
        take(() {
          take(a ? (int y) { if (a) {} } : null);
        });
      });
    }
    ''',
  'a closure in the else branch of ?:, inside three functions': '''
    void f(bool a) {
      take(() {
        take(() {
          take(a ? null : (int y) { if (a) {} });
        });
      });
    }
    ''',
  'closures in both branches of ?:, inside three functions': '''
    void f(bool a) {
      take(() {
        take(() {
          take(a ? () { if (a) {} } : () { if (a) {} });
        });
      });
    }
    ''',
  'an arrow closure in a ?: branch, inside three functions': '''
    void f(bool a) {
      take(() {
        take(() {
          take(a ? (d) => a ? 1 : 2 : null);
        });
      });
    }
    ''',
  'a closure in a nested ?:, inside three functions': '''
    void f(bool a, bool b) {
      take(() {
        take(() {
          take(a ? (b ? () { if (a) {} } : null) : null);
          take(a ? null : b ? null : () { if (a) {} });
        });
      });
    }
    ''',
  'a closure in a ?: branch, inside four functions': '''
    void f(bool a) {
      take(() {
        take(() {
          take(() {
            take(a ? () { if (a) {} } : null);
          });
        });
      });
    }
    ''',
  'a closure in a ?: branch, inside two functions': '''
    void f(bool a) {
      take(() {
        take(a ? () { if (a) {} } : null);
      });
    }
    ''',
  'a closure in a ?: branch, in a function with structural complexity': '''
    void f(bool a) {
      if (a) {}
      take(() {
        take(() {
          take(a ? () { if (a) {} } : null);
        });
      });
    }
    ''',
  'a Flutter-style builder with ?: callbacks': '''
    Widget build(BuildContext context) {
      return LayoutBuilder(
        builder: (context, constraints) {
          return Stack(children: [
            for (final cell in cells)
              GestureDetector(
                onPanStart: editable ? (d) { if (d.x > 0) {} } : null,
                onPanUpdate: editable ? (d) => move(d) : null,
                onTap: () => select(cell),
              ),
          ]);
        },
      );
    }
    ''',
  'a closure in a ?: branch at file scope': '''
    final f = a ? () { if (a) {} } : null;
    ''',
  'a closure in a ?: branch in a field initializer': '''
    class C {
      final f = a ? () { if (a) {} } : null;
    }
    ''',
  'a closure in a ?: branch in a method': '''
    class C {
      void m(bool a) {
        take(() {
          take(() {
            take(a ? () { if (a) {} } : null);
          });
        });
      }
    }
    ''',
  'a closure in a ?: branch in a constructor': '''
    class C {
      C(bool a) {
        take(() {
          take(() {
            take(a ? () { if (a) {} } : null);
          });
        });
      }
    }
    ''',
  'nested local functions': '''
    void f(bool a) {
      void g() {
        void h() {
          if (a) {}
        }
      }
    }
    ''',
  'if, else if and else': '''
    void f(int x) {
      if (x > 0) {
      } else if (x < 0) {
        if (x < -1) {}
      } else {
        if (x == 0) {}
      }
    }
    ''',
  'loops': '''
    void f(List<int> xs) {
      for (final x in xs) { if (x > 0) {} }
      for (var i = 0; i < 1; i++) { if (i > 0) {} }
      while (xs.isEmpty) { if (xs.isEmpty) {} }
      do { if (xs.isEmpty) {} } while (xs.isEmpty);
    }
    ''',
  'switch statements and expressions': '''
    int f(Object x) {
      switch (x) {
        case 1:
          if (x == 1) {}
        case int y when y > 2:
          if (y > 3) {}
        default:
          if (x == 0) {}
      }
      return switch (x) { 1 => 1, _ => 0 };
    }
    ''',
  'try, catch and finally': '''
    void f(bool a) {
      try {
        if (a) {}
      } on StateError catch (e) {
        if (a) {}
      } catch (e) {
        if (a) {}
      } finally {
        if (a) {}
      }
    }
    ''',
  'labeled break and continue': '''
    void f(List<int> xs) {
      outer:
      for (final x in xs) {
        for (final y in xs) {
          if (x == y) continue outer;
          if (x > y) break outer;
        }
      }
    }
    ''',
  'logical operators and ?: in conditions': '''
    void f(bool a, bool b, bool c) {
      if (a && b || c) {}
      final x = a ? (b ? 1 : 2) : (c ? 3 : 4);
      while ((a || b) && !c) {}
    }
    ''',
  'collection if and for': '''
    List<int> f(List<int> xs, bool a) => [
      if (a) 1 else 2,
      for (final x in xs) if (x > 0) x,
    ];
    ''',
};

Future<void> main() async {
  test('zero_complexity', () {
    final issues = parseSource('''
      void zero_complexity() {}  
      ''');

    expect(issues, equals([]));
  });

  test('single_if', () {
    final issues = parseSource('''
      void single_if() {
        if (x) {} // +1
      }
      ''');
    expect(issues.first.complexity, equals(1));
  });

  test('if_else_complexity', () {
    final issues = parseSource('''
      void if_else_complexity() {
        if (condition) {        // +1
        } else if (condition) { // +1
        } else {}               // +1
      }
      ''');
    expect(issues.first.complexity, equals(3));
  });

  test('else_nesting', () {
    final issues = parseSource('''
      void else_nesting() {
        if (condition) {      // +1
        } else {              // +1 (nesting level +1)
            if (condition) {} // +2
        }
      }
      ''');
    expect(issues.first.complexity, equals(4));
  });

  test('else_nested', () {
    final issues = parseSource('''
      void else_nested() {
        if (condition) {      // +1 (nesting level +1)
          if (condition) {    // +2
          } else {}           // +1
        }
      }
      ''');
    expect(issues.first.complexity, equals(4));
  });

  test('if_nested', () {
    final issues = parseSource('''
      void if_nested() {
        if (condition)          // +1 (nesting level +1)
          if (condition)        // +2 (nesting level +1)
            if (condition) {}   // +3
      }
      ''');
    expect(issues.first.complexity, equals(6));
  });

  test('else_if_nesting', () {
    final issues = parseSource('''
      void else_if_nesting() {
        if (condition) {         // +1
        } else if (condition) {  // +1 (nesting level +1)
          if (condition) {}      // +2
        }
      }
      ''');
    expect(issues.first.complexity, equals(4));
  });

  test('loops_complexity', () {
    final issues = parseSource('''
      void loops_complexity() {
        while (condition) {                 // +1 (nesting level +1)
          if (condition) {}                 // +2
        }

        do {                                // +1 (nesting level +1)
          if (condition) {}                 // +2
        } while (condition);

        for (i = 0; i < length; i++) {      // +1 (nesting level +1)
          if (condition) {}                 // +2

          for (i = 0; i < length; i++) {}  // +2
        }

        for (final x in obj) {                    // +1 (nesting level +1)
          if (condition) {}                 // +2
        }
      }
      ''');
    expect(issues.first.complexity, equals(14));
  });

  test('switch_complexity', () {
    final issues = parseSource('''
      void switch_complexity() {
        if (condition) {                 // +1 (nesting level +1)
          switch (expr) {                // +2 (nesting level +1)
            case "1":
              if (condition) {}          // +3
              break;
            case "2":
              break;
            default:
              foo();
          }
        }
      }
      ''');
    expect(issues.first.complexity, equals(6));
  });

  test('jump_statements_no_complexity', () {
    final issues = parseSource('''
      void jump_statements_no_complexity() {
        if (condition)           // +1
          return;
        else if (condition)      // +1
          return 42;

        label:
        while (condition) {      // +1 (nesting level +1)
          if (condition)         // +2
            break;
          else if (condition)    // +1
            continue;
        }
      }
      ''');
    expect(issues.first.complexity, equals(6));
  });

  test('break_continue_with_label', () {
    final issues = parseSource('''
      void break_continue_with_label() {
        label:
        while (condition) {      // +1
          break label;           // +1
          continue label;        // +1
        }
      }
      ''');
    expect(issues.first.complexity, equals(3));
  });

  test('try_catch', () {
    final issues = parseSource('''
      void try_catch() {
        try {
          if (condition) {}      // +1
        } catch (someError) {    // +1 (nesting level +1)
          if (condition)  {}     // +2
        } finally {
          if (condition) {}      // +1
        }
      }
      ''');
    expect(issues.first.complexity, equals(5));
  });

  test('try_finally', () {
    final issues = parseSource('''
      void try_finally() {
        try {
          if (condition) {}      // +1
        } finally {
          if (condition) {}      // +1
        }
      }
      ''');
    expect(issues.first.complexity, equals(2));
  });

  test('check_secondaries', () {
    final issues = parseSource('''
      void check_secondaries() {
        if (condition) {       // +1 "if"
          if (condition) {} else {} // +2 "if", +1 "else"
          try {}
          catch (someError) {} // +2 "catch"
        } else { // +1
        }

        foo:
        while (cond) { // +1 "while"
          break foo; // +1 "break"
        }

        a ? 1 : 2; // +1 "?"

        switch (a) {} // +1 "switch"

        return foo(a && b) && c; // +1 "&&", +1 "&&"
      }
      ''');
    expect(issues.first.complexity, equals(13));
  });

  test('and_or_locations', () {
    final issues = parseSource('''
      void and_or_locations() {
        foo(1 && 2 || 3 && 4);
      }
      ''');
    expect(issues.first.complexity, equals(3));
  });

  test('and_or', () async {
    final issues = parseSource('''
      void and_or() {
        foo(1 && 2 && 3 && 4); // +1
        foo((1 && 2) && (3 && 4)); // +1
        foo(((1 && 2) && 3) && 4); // +1
        foo(1 && (2 && (3 && 4))); // +1
        foo(1 || 2 || 3 || 4); // +1
        foo(1 && 2 || 3 || 4); // +2
        foo(1 && 2 || 3 && 4); // +3
        foo(1 && 2 && !(3 && 4)); // +2
      }
      ''');
    expect(issues.first.complexity, equals(12));
  });

  test('conditional_expression', () {
    final issues = parseSource('''
      void conditional_expression() {
        return condition ? trueValue : falseValue;
      }
      ''');
    expect(issues.first.complexity, equals(1));
  });

  test('nested_conditional_expression', () {
    final issues = parseSource('''
      void nested_conditional_expression() {
        x = condition1 ? (condition2 ? trueValue2 : falseValue2) : falseValue1 ; // +3
        x = condition1 ? trueValue1 : (condition2 ? trueValue2 : falseValue2)  ; // +3
        x = condition1 ? (condition2 ? trueValue2 : falseValue2) : (condition3 ? trueValue3 : falseValue3); // +5
      }
      ''');
    expect(issues.first.complexity, equals(11));
  });

  test('complexity_in_conditions', () {
    final issues = parseSource('''
      void complexity_in_conditions(a, b) {
        if (a && b) {                            // +1(if) +1(&&)
          a && b;                                // +1 (no nesting)
        }
        while (a && b) {}                        // +1(while) +1(&&)
        do {} while (a && b);                     // +1(do) +1(&&)
        for (var i = a && b; a && b; a && b) {}  // +1(for) +1(&&)  +1(&&)  +1(&&)
      }
      ''');
    expect(issues.first.complexity, equals(11));
  });

  test('arrow_function', () {
    final issues = parseSource('''
      var arrowFunction = (bool x, bool y) => a && b;
      ''');
    expect(issues.first.complexity, equals(1));
  });

  test('function_expression', () {
    final issues = parseSource('''
      var functionExpression = (bool a, bool b) { return a && b; };
      ''');
    expect(issues.first.complexity, equals(1));
  });

  test('class_method', () {
    final issues = parseSource('''
      class A {
        methodABC() {
          if (condition) {  // +1
          }
        }
      }
      ''');
    expect(issues.first.complexity, equals(1));
  });

  test('constructor', () {
    final issues = parseSource('''
      class A {
        A() {
          if (condition) {} // +1
        }
      }
      ''');
    expect(issues.first.complexity, equals(1));
  });

  test('nesting_func_no_complexity', () {
    final issues = parseSource('''
      void nesting_func_no_complexity() {
        void nested_func() { // Noncompliant
          if (condition) {}      // +1
        }
      }
      ''');
    expect(issues.first.complexity, equals(1));
  });

  test('nesting_func_with_complexity', () {
    final issues = parseSource('''
      void nesting_func_with_complexity() {  // Noncompliant
        if (condition) {}          // +1
        void nested_func() {   // (nesting level +1)
          if (condition) {}        // +2
        }
      }
      ''');
    expect(issues.first.complexity, equals(3));
  });

  test('nesting_func_with_not_structural_complexity', () {
    final issues = parseSource('''
      void nesting_func_with_not_structural_complexity() {  // Noncompliant
        return a && b;             // +1
        void nested_func() {   // Noncompliant
          if (condition) {}        // +1
        }
      }
      ''');

    expect(issues.first.complexity, equals(1));
    expect(issues[1].complexity, equals(1));
  });

  test('two_level_function_nesting', () {
    final issues = parseSource('''
      void two_level_function_nesting() {
        void nested1() {      // Noncompliant
          void nested2() {    // (nesting +1)
            if (condition) {}     // +2
          }
        }
      }
      ''');

    expect(issues.first.complexity, equals(2));
  });

  test('two_level_function_nesting_2', () {
    final issues = parseSource('''
      void two_level_function_nesting_2() {
        void nested1() {     // Noncompliant
          if (condition) {}      // +1
          void nested2() {   // (nesting +1)
            if (condition) {}    // +2
          }
        }
      }
      ''');

    expect(issues.first.complexity, equals(3));
  });

  test('with_complexity_after_nested_function', () {
    final issues = parseSource('''
      void with_complexity_after_nested_function() { // Noncompliant
        void nested_func() {   // (nesting level +1)
          if (condition) {}        // +2
        }
        if (condition) {}          // +1
      }
      ''');

    expect(issues.first.complexity, equals(3));
  });

  test('nested_async_method', () {
    final issues = parseSource('''
      void nested_async_method() {
        var method = () async {
            if (condition) {}      // +1
        };
      }
      ''');

    expect(issues.first.complexity, equals(1));
  });

  test('nested_async_method', () {
    final issues = parseSource('''
      void nested_async_method() {
        var method = () async {
            if (condition) {}      // +1
        };
      }
      ''');

    expect(issues.first.complexity, equals(1));
  });

  group('nesting does not leak', () {
    // A closure that is directly a branch of `?:`, three or more functions
    // deep, used to add one nesting level that was never taken off.
    const ternaryClosures = '''
      void take(Object? f) {}

      void outer(bool a) {
        take(() {
          take(() {
            take(a ? (int y) {} : null);
            take(a ? (int y) {} : null);
            take(a ? (int y) {} : null);
            take(a ? (int y) {} : null);
          });
        });
      }
      ''';

    test('into a later function in the file', () {
      final issues = parseSource('''
        $ternaryClosures

        int later(int x) {
          if (x > 0) {          // +1
            if (x > 1) {        // +2
              if (x > 2) {      // +3
                return 3;
              }
            }
          }
          return 0;
        }
        ''');

      expect(issues.last.token.lexeme, equals('later'));
      expect(issues.last.complexity, equals(6));
    });

    test('into a later method of a class', () {
      final issues = parseSource('''
        $ternaryClosures

        class C {
          void m(bool x) {
            if (x) {}           // +1
          }
        }
        ''');

      expect(issues.last.token.lexeme, equals('m'));
      expect(issues.last.complexity, equals(1));
    });

    test('into code after the closure in the same function', () {
      final issues = parseSource('''
        void outer(bool a) {
          take(() {
            take(() {                         // (nesting +1)
              take(a ? (int y) {} : null);    // +2
              if (a) {}                       // +2
            });
          });
        }
        ''');

      expect(issues.single.complexity, equals(4));
    });

    test('while a ternary-branch closure still nests its own body', () {
      final issues = parseSource('''
        void outer(bool a) {
          take(() {
            take(() {                               // (nesting +1)
              take(a ? () { if (a) {} } : null);    // +2, then +4:
            });                                     // ?: and closure
          });                                       // each nest
        }
        ''');

      expect(issues.single.complexity, equals(6));
    });

    test('out of a file-scope ternary-branch closure', () {
      final issues = parseSource('''
        final f = a ? () { if (a) {} } : null;

        void later(bool x) {
          if (x) {}             // +1
        }
        ''');

      expect(issues.last.token.lexeme, equals('later'));
      expect(issues.last.complexity, equals(1));
    });

    test('in each branch of ?: alike', () {
      int scoreWith(String ternary) => parseSource('''
        void outer(bool a) {
          take(() {
            take(() {
              take($ternary);
            });
          });
        }
        ''').single.complexity;

      final thenBranch = scoreWith('a ? () { if (a) {} } : null');
      expect(thenBranch, equals(6));
      expect(scoreWith('a ? null : () { if (a) {} }'), equals(thenBranch));
      expect(scoreWith('a ? (d) => a ? 1 : 2 : null'), equals(thenBranch));
    });

    group('after', () {
      const later = '''
        int later(int x) {
          if (x > 0) {          // +1
            if (x > 1) {        // +2
              if (x > 2) {      // +3
                return 3;
              }
            }
          }
          return 0;
        }
        ''';

      for (final MapEntry(key: name, value: code) in nestingProneCode.entries) {
        test(name, () {
          final visitor = visitSource('$code\n$later');

          expect(visitor.nesting, equals(0));
          expect(visitor.enclosingFunctions, isEmpty);
          expect(visitor.issues.last.token.lexeme, equals('later'));
          expect(visitor.issues.last.complexity, equals(6));
        });
      }

      test('all of the above in one file', () {
        final visitor = visitSource('${nestingProneCode.values.join()}$later');

        expect(visitor.nesting, equals(0));
        expect(visitor.issues.last.token.lexeme, equals('later'));
        expect(visitor.issues.last.complexity, equals(6));
      });

      test('all of the above, as methods of one class', () {
        final methods = nestingProneCode.values
            // Functions only: leave out the classes and file-scope variables.
            .where((code) => !code.trimLeft().startsWith(RegExp('class|final')))
            .join();
        final visitor = visitSource('class C {\n$methods\n$later\n}');

        expect(visitor.nesting, equals(0));
        expect(visitor.issues.last.token.lexeme, equals('later'));
        expect(visitor.issues.last.complexity, equals(6));
      });
    });
  });

  group('issue location', () {
    test('a top-level function is reported at its name', () {
      final issues = parseSource('''
        void outer() {
          if (condition) {}
        }
        ''');

      expect(issues.map((issue) => issue.token.lexeme), equals(['outer']));
    });

    test('a method is reported at its name', () {
      final issues = parseSource('''
        class A {
          void outer() {
            if (condition) {}
          }
        }
        ''');

      expect(issues.map((issue) => issue.token.lexeme), equals(['outer']));
    });

    test('a nested function in a method is reported at its own name', () {
      final issues = parseSource('''
        class A {
          void outer() {
            void inner() {
              if (condition) {}
            }
          }
        }
        ''');

      expect(issues.map((issue) => issue.token.lexeme), equals(['inner']));
    });

    test('a closure assigned to a variable is reported at the variable', () {
      final issues = parseSource('''
        class A {
          void outer() {
            final check = () {
              if (condition) {}
            };
          }
        }
        ''');

      expect(issues.map((issue) => issue.token.lexeme), equals(['check']));
    });

    test('each anonymous closure is reported at its own parameter list', () {
      const source = '''
        void main() {
          test('first', () {
            if (a) {}
          });
          test('second', () {
            if (b) {}
          });
        }
        ''';
      final issues = parseSource(source);

      final firstClosure = source.indexOf('() {', source.indexOf("'first'"));
      final secondClosure = source.indexOf('() {', source.indexOf("'second'"));
      expect(
        issues.map((issue) => issue.token.offset),
        equals([firstClosure, secondClosure]),
      );
    });
  });
}
