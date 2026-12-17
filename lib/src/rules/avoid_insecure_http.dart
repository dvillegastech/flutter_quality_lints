import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

import '../rule_doc.dart';

/// Reports URLs that use plain `http://`.
class AvoidInsecureHttp extends AnalysisRule {
  AvoidInsecureHttp() : super(name: doc.name, description: doc.summary);

  static const LintCode code = LintCode(
    'avoid_insecure_http',
    "This URL uses unencrypted 'http://'.",
    correctionMessage: "Try using 'https://'.",
  );

  static const RuleDoc doc = RuleDoc(
    name: 'avoid_insecure_http',
    category: RuleCategory.security,
    hasQuickFix: true,
    summary:
        'Reports URL literals that use http:// for a host that is not local.',
    rationale:
        'Plain HTTP traffic can be read and modified by anyone on the '
        'network. iOS (App Transport Security) and Android 9+ block '
        'cleartext requests by default, so these URLs often fail in release '
        'builds even when they work in a debug session.',
    bad: "final uri = Uri.parse('http://api.example.com/v1/users');",
    good: "final uri = Uri.parse('https://api.example.com/v1/users');",
    howToFix:
        'Change the scheme to `https://`. If the server really has no TLS, '
        'do not add cleartext exceptions to the manifest or Info.plist to '
        'make the warning go away; report it to the developer instead. '
        'Local addresses (localhost, 127.0.0.1, 10.0.2.2, private ranges) '
        'and XML namespace URIs are not reported.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (context.isInTestDirectory) return;
    final visitor = _Visitor(this);
    registry.addSimpleStringLiteral(this, visitor);
    registry.addStringInterpolation(this, visitor);
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  static final _url = RegExp(r'^http://([^/:?#\s]+)', caseSensitive: false);

  static final _localHost = RegExp(
    r'^(localhost|127\.\d+\.\d+\.\d+|0\.0\.0\.0|10\.\d+\.\d+\.\d+|'
    r'192\.168\.\d+\.\d+|172\.(1[6-9]|2\d|3[01])\.\d+\.\d+|\[::1\]|'
    r'.*\.local|.*\.localhost|.*\.test)$',
    caseSensitive: false,
  );

  /// Hosts of identifiers that look like URLs but are never fetched.
  static const _namespaceHosts = {
    'www.w3.org',
    'schemas.android.com',
    'schemas.xmlsoap.org',
    'schemas.microsoft.com',
    'schemas.openxmlformats.org',
    'ns.adobe.com',
    'purl.org',
    'json-schema.org',
    'xmlns.com',
    'www.apple.com',
  };

  final AnalysisRule rule;

  @override
  void visitSimpleStringLiteral(SimpleStringLiteral node) {
    if (_isInsecure(node.value)) rule.reportAtNode(node);
  }

  @override
  void visitStringInterpolation(StringInterpolation node) {
    final first = node.elements.first;
    if (first is InterpolationString && _isInsecure(first.value)) {
      rule.reportAtNode(node);
    }
  }

  bool _isInsecure(String value) {
    final host = _url.firstMatch(value)?.group(1);
    if (host == null) return false;
    if (_localHost.hasMatch(host)) return false;
    return !_namespaceHosts.contains(host.toLowerCase());
  }
}
