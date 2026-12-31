import 'dart:io';

import 'package:keel/keel.dart';
import 'package:keel/src/fs_utils.dart';
import 'package:test/test.dart';

void main() {
  group('naming', () {
    group('GIVEN names in several casings', () {
      group('WHEN they are converted', () {
        test('THEN snake, pascal and camel case agree', () {
          // Act & Assert
          for (final raw in [
            'AccountList',
            'account-list',
            'accountList',
            'account_list'
          ]) {
            expect(toSnakeCase(raw), 'account_list', reason: raw);
          }
          expect(toPascalCase('account-list'), 'AccountList');
          expect(toCamelCase('account_list'), 'accountList');
        });
      });
    });

    group('GIVEN package names', () {
      group('WHEN they are validated', () {
        test('THEN reserved words and bad shapes are rejected', () {
          // Act & Assert
          expect(isValidPackageName('orders'), isTrue);
          expect(isValidPackageName('2fast'), isFalse);
          expect(isValidPackageName('Orders'), isFalse);
          expect(isValidPackageName('class'), isFalse);
          expect(isValidPackageName('flutter'), isFalse);
        });
      });
    });
  });

  group('renderTemplate', () {
    group('GIVEN variables and blocks', () {
      group('WHEN a template is rendered', () {
        test('THEN it substitutes variables', () {
          // Act & Assert
          expect(renderTemplate('class {{pascal}}Page', {'pascal': 'Orders'}),
              'class OrdersPage');
        });

        test('THEN it keeps only the active branch and leaves no blank line',
            () {
          // Arrange
          const source = 'a\n{{#if flag}}\nyes\n{{else}}\nno\n{{/if}}\nb\n';

          // Act & Assert
          expect(renderTemplate(source, {'flag': true}), 'a\nyes\nb\n');
          expect(renderTemplate(source, {'flag': false}), 'a\nno\nb\n');
        });

        test('THEN it supports nested blocks and unless', () {
          // Arrange
          const source =
              '{{#if a}}[{{#if b}}ab{{/if}}{{#unless b}}a{{/unless}}]{{/if}}';

          // Act & Assert
          expect(renderTemplate(source, {'a': true, 'b': true}), '[ab]');
          expect(renderTemplate(source, {'a': true, 'b': false}), '[a]');
          expect(renderTemplate(source, {'a': false, 'b': true}), '');
        });

        test('THEN an unknown variable is an error', () {
          // Act & Assert
          expect(
              () => renderTemplate('{{missing}}', {}), throwsFormatException);
        });
      });
    });

    group('GIVEN a template path', () {
      group('WHEN it is rendered', () {
        test('THEN it fills tokens, strips .tmpl and maps dot_ to a dot', () {
          // Act & Assert
          expect(
            renderPath(
                'lib/[snake]/[snake]_page.dart.tmpl', {'snake': 'orders'}),
            'lib/orders/orders_page.dart',
          );
          expect(renderPath('dot_gitignore.tmpl', {}), '.gitignore');
        });
      });
    });
  });

  group('insertAlphabetical', () {
    final exports = RegExp(r"^export 'routes/.*';");

    group('GIVEN sorted sibling lines', () {
      group('WHEN a new line is inserted', () {
        test('THEN it lands in alphabetical position', () {
          // Arrange
          const content =
              "a\nexport 'routes/a/a.dart';\nexport 'routes/c/c.dart';\nz";

          // Act
          final updated = insertAlphabetical(
            content: content,
            line: "export 'routes/b/b.dart';",
            linePattern: exports,
          );

          // Assert
          expect(
            updated,
            "a\nexport 'routes/a/a.dart';\nexport 'routes/b/b.dart';\nexport 'routes/c/c.dart';\nz",
          );
        });

        test('THEN it is idempotent', () {
          // Arrange
          const content = "export 'routes/a/a.dart';";

          // Act & Assert
          expect(
            insertAlphabetical(
                content: content, line: content, linePattern: exports),
            content,
          );
        });

        test('THEN it uses the fallback anchor when there are no siblings', () {
          // Act
          final updated = insertAlphabetical(
            content: 'x\n// keel:routes\n',
            line: "export 'routes/a/a.dart';",
            linePattern: exports,
            fallbackAnchor: '// keel:routes',
          );

          // Assert
          expect(updated, "x\nexport 'routes/a/a.dart';\n// keel:routes\n");
        });

        test('THEN it returns the content unchanged when no anchor exists', () {
          // Act & Assert
          expect(
            insertAlphabetical(content: 'x', line: 'y', linePattern: exports),
            'x',
          );
        });
      });
    });
  });

  group('KeelConfig', () {
    group('GIVEN a saved config', () {
      group('WHEN it is loaded from a nested directory', () {
        test('THEN discover walks up and round-trips the values', () {
          // Arrange
          final dir = Directory.systemTemp.createTempSync('keel_config_');
          KeelConfig(
            root: dir.path,
            app: 'my_app',
            org: 'com.acme',
            modulePath: 'packages',
            dsPrefix: 'Ui',
            aiTools: const ['kiro', 'claude'],
          ).save();
          final nested = Directory('${dir.path}/a/b')
            ..createSync(recursive: true);

          // Act
          final config = KeelConfig.discover(from: nested.path);

          // Assert
          expect(config.app, 'my_app');
          expect(config.org, 'com.acme');
          expect(config.modulePath, 'packages');
          expect(config.corePath, 'packages/core');
          expect(config.dsPrefix, 'Ui');
          expect(config.aiTools, ['kiro', 'claude']);
        });

        test('THEN a directory without keel.yaml is a clear error', () {
          // Arrange
          final dir = Directory.systemTemp.createTempSync('keel_empty_');

          // Act & Assert
          expect(
            () => KeelConfig.discover(from: dir.path),
            throwsA(isA<KeelException>()),
          );
        });
      });
    });
  });
}
