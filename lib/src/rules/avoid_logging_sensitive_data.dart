import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

import '../rule_doc.dart';

/// Reports credentials and personal data passed to logging calls.
class AvoidLoggingSensitiveData extends AnalysisRule {
  AvoidLoggingSensitiveData() : super(name: doc.name, description: doc.summary);

  static const LintCode code = LintCode(
    'avoid_logging_sensitive_data',
    "'{0}' looks like sensitive data and is written to the log.",
    correctionMessage: 'Try removing it from the log message.',
  );

  static const RuleDoc doc = RuleDoc(
    name: 'avoid_logging_sensitive_data',
    category: RuleCategory.security,
    summary:
        'Reports variables named like credentials (password, token, '
        'apiKey, cvv...) passed to print, debugPrint, log or a logger.',
    rationale:
        'Logs outlive the debugging session: they are readable with adb '
        'logcat, end up in crash reports and analytics, and get pasted into '
        'issues. Debug prints left behind by a developer or an AI assistant '
        'are a common way tokens and passwords leak.',
    bad: r'''
print('login with $email / $password');
logger.d('token: $accessToken');''',
    good: r'''
logger.d('login requested for user ${user.id}');''',
    howToFix:
        'Remove the sensitive value from the message; log a non-sensitive '
        'identifier or just the event instead. Do not replace it with a '
        'partially masked or hashed version of the same secret, and do not '
        'rename the variable to avoid the rule. If the print was only a '
        'debugging aid, delete the whole statement.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (context.isInTestDirectory) return;
    registry.addMethodInvocation(this, _Visitor(this));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  static const _logFunctions = {'print', 'debugPrint', 'log'};

  static const _loggerMethods = {
    't',
    'v',
    'd',
    'i',
    'w',
    'e',
    'f',
    'wtf',
    'log',
    'trace',
    'verbose',
    'debug',
    'info',
    'warning',
    'warn',
    'error',
    'severe',
    'fatal',
    'shout',
    'config',
    'fine',
    'finer',
    'finest',
  };

  static final _loggerName = RegExp(r'^_?(log|logger)$', caseSensitive: false);

  final AnalysisRule rule;

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (!_isLogCall(node)) return;
    final finder = _SensitiveIdentifierFinder();
    node.argumentList.accept(finder);
    for (final identifier in finder.found) {
      rule.reportAtNode(identifier, arguments: [identifier.name]);
    }
  }

  bool _isLogCall(MethodInvocation node) {
    final name = node.methodName.name;
    final target = node.realTarget;
    if (_logFunctions.contains(name)) {
      // `print(...)`, `debugPrint(...)` or `developer.log(...)`.
      if (target == null) return true;
      if (target is SimpleIdentifier && target.name == 'developer') {
        return true;
      }
    }
    if (!_loggerMethods.contains(name)) return false;
    final receiver = switch (target) {
      SimpleIdentifier() => target.name,
      PrefixedIdentifier() => target.identifier.name,
      PropertyAccess() => target.propertyName.name,
      _ => null,
    };
    return receiver != null && _loggerName.hasMatch(receiver);
  }
}

class _SensitiveIdentifierFinder extends RecursiveAstVisitor<void> {
  static final _sensitive = RegExp(
    r'(passw(or)?d|passphrase|secret|token|api_?key|private_?key|'
    r'credential|authorization|cvv|cvc|ssn|card_?number|pin_?code)',
    caseSensitive: false,
  );

  /// Names that mention a secret but hold metadata about it.
  static final _metadata = RegExp(
    r'(count|length|type|label|hint|field|error|expiry|expires\w*|'
    r'controller|focus\w*|visible|valid\w*|strength|key_?name|url|uri|'
    r'service|repository|manager|provider|store|storage|client|bloc|cubit|'
    r'notifier|state)$',
    caseSensitive: false,
  );

  final List<SimpleIdentifier> found = [];

  @override
  void visitMethodInvocation(MethodInvocation node) {
    // The name of an invoked method is not data: `tokenService.refresh()`.
    node.target?.accept(this);
    node.argumentList.accept(this);
  }

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    final name = node.name;
    if (_sensitive.hasMatch(name) && !_metadata.hasMatch(name)) {
      found.add(node);
    }
  }
}
