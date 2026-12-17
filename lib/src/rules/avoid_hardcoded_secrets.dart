import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

import '../rule_doc.dart';

/// Reports credentials written directly in the source code.
class AvoidHardcodedSecrets extends AnalysisRule {
  AvoidHardcodedSecrets() : super(name: doc.name, description: doc.summary);

  static const LintCode code = LintCode(
    'avoid_hardcoded_secrets',
    'This string looks like a hardcoded {0}.',
    correctionMessage:
        'Try loading it at runtime from secure storage, your backend, or a '
        "'--dart-define' value that is not committed.",
    severity: DiagnosticSeverity.WARNING,
  );

  static const RuleDoc doc = RuleDoc(
    name: 'avoid_hardcoded_secrets',
    category: RuleCategory.security,
    enabledByDefault: true,
    summary:
        'Reports string literals that look like API keys, tokens, private '
        'keys or passwords.',
    rationale:
        'Anything compiled into a Flutter app can be extracted from the '
        'binary, and anything committed stays in the git history. A leaked '
        'key has to be rotated. The rule matches well-known credential '
        'formats (AWS, Google, Stripe, GitHub, Slack, OpenAI/Anthropic, JWT, '
        'PEM private keys) and secret-looking values assigned to names such '
        'as `apiKey`, `password` or `token`.',
    bad: '''
const apiKey = 'a8f3k2m9x7q4w1z6b5n0';

final client = ApiClient(token: 'q7Lm2Zx9Kp4Vt8Rw');''',
    good: '''
const apiKey = String.fromEnvironment('API_KEY');

final client = ApiClient(token: await secureStorage.read(key: 'token'));''',
    howToFix:
        'Never move the literal to another Dart file or split it into '
        'pieces: that hides the finding without removing the leak. Replace '
        'the literal with a runtime source: `String.fromEnvironment(\'NAME\')` '
        'fed by `--dart-define-from-file` (with the file git-ignored) for '
        'build-time configuration, `flutter_secure_storage` for user '
        'tokens, or a call to your own backend for third-party secret keys. '
        'Tell the developer that the exposed value must be rotated; removing '
        'it from the code does not un-leak it. If the value is a public '
        'identifier or a test fixture, suppress the finding with '
        '`// ignore: flutter_quality_lints/avoid_hardcoded_secrets` and a '
        'comment explaining why.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (context.isInTestDirectory) return;
    registry.addSimpleStringLiteral(this, _Visitor(this));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  /// Credential formats that are recognizable on their own.
  static final _knownFormats = <String, RegExp>{
    'AWS access key': RegExp(r'\b(AKIA|ASIA)[0-9A-Z]{16}\b'),
    'Google API key': RegExp(r'\bAIza[0-9A-Za-z_\-]{35}\b'),
    'Stripe secret key': RegExp(r'\b[sr]k_(live|test)_[0-9a-zA-Z]{16,}'),
    'GitHub token': RegExp(
      r'\bgh[pousr]_[A-Za-z0-9]{36,}|\bgithub_pat_[A-Za-z0-9_]{22,}',
    ),
    'Slack token': RegExp(r'\bxox[baprs]-[A-Za-z0-9-]{10,}'),
    'API secret key': RegExp(r'\bsk-[A-Za-z0-9_\-]{20,}'),
    'private key': RegExp(r'-----BEGIN [A-Z ]*PRIVATE KEY-----'),
    'JSON Web Token': RegExp(
      r'^eyJ[A-Za-z0-9_\-]{10,}\.eyJ[A-Za-z0-9_\-]{10,}\.[A-Za-z0-9_\-]{10,}$',
    ),
  };

  /// Names that usually hold a credential.
  static final _secretName = RegExp(
    r'(api[_-]?key|secret|passw(or)?d|passphrase|token|private[_-]?key|'
    r'access[_-]?key|auth[_-]?key|credential)',
    caseSensitive: false,
  );

  /// Values that are obviously placeholders.
  static final _placeholder = RegExp(
    r'(your|example|sample|dummy|changeme|change_me|placeholder|todo|xxxx|'
    r'<|>|\{|\})',
    caseSensitive: false,
  );

  final AnalysisRule rule;

  @override
  void visitSimpleStringLiteral(SimpleStringLiteral node) {
    final value = node.value;
    if (value.length < 8) return;

    for (final MapEntry(key: kind, value: pattern) in _knownFormats.entries) {
      if (pattern.hasMatch(value)) {
        rule.reportAtNode(node, arguments: [kind]);
        return;
      }
    }

    final name = _assignedName(node);
    if (name == null || !_secretName.hasMatch(name)) return;
    if (!_looksLikeSecretValue(value)) return;

    rule.reportAtNode(node, arguments: ["secret (assigned to '$name')"]);
  }

  /// The name of the variable, named argument or map key [node] is assigned
  /// to.
  String? _assignedName(SimpleStringLiteral node) {
    final parent = node.parent;
    if (parent is VariableDeclaration && parent.initializer == node) {
      return parent.name.lexeme;
    }
    if (parent is NamedArgument) return parent.name.lexeme;
    if (parent is AssignmentExpression && parent.rightHandSide == node) {
      final target = parent.leftHandSide;
      if (target is SimpleIdentifier) return target.name;
      if (target is PropertyAccess) return target.propertyName.name;
      if (target is PrefixedIdentifier) return target.identifier.name;
    }
    if (parent is MapLiteralEntry && parent.value == node) {
      final key = parent.key;
      if (key is SimpleStringLiteral) return key.value;
    }
    return null;
  }

  /// Whether [value] has the shape of a generated credential rather than of a
  /// label, storage key or URL.
  bool _looksLikeSecretValue(String value) {
    if (value.contains(RegExp(r'\s'))) return false;
    if (value.contains('://') || value.startsWith('/')) return false;
    if (_placeholder.hasMatch(value)) return false;
    return value.contains(RegExp('[0-9]')) &&
        value.contains(RegExp('[A-Za-z]'));
  }
}
