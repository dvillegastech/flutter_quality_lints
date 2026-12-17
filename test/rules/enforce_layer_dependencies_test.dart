import 'package:flutter_quality_lints/src/rules/enforce_layer_dependencies.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../support/flutter_stubs.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(EnforceLayerDependenciesTest);
  });
}

@reflectiveTest
class EnforceLayerDependenciesTest extends FlutterRuleTest {
  @override
  void setUp() {
    rule = EnforceLayerDependencies();
    super.setUp();
  }

  Future<void> test_reportsDomainImportingData() async {
    newFile('$testPackageLibPath/features/auth/data/auth_api.dart', r'''
class AuthApi {}
''');
    newFile('$testPackageLibPath/features/auth/domain/user.dart', r'''
class User {}
''');
    newFile(
      '$testPackageLibPath/features/auth/presentation/login_page.dart',
      r'''
class LoginPage {}
''',
    );
    newFile('$testPackageLibPath/core/logger.dart', r'''
class Logger {}
''');
    await expectLints(r'''
import [!'../../data/auth_api.dart'!];

AuthApi? api;
''', path: 'features/auth/domain/usecases/sign_in.dart');
  }

  Future<void> test_reportsDomainImportingPresentationByPackageUri() async {
    newFile('$testPackageLibPath/features/auth/data/auth_api.dart', r'''
class AuthApi {}
''');
    newFile('$testPackageLibPath/features/auth/domain/user.dart', r'''
class User {}
''');
    newFile(
      '$testPackageLibPath/features/auth/presentation/login_page.dart',
      r'''
class LoginPage {}
''',
    );
    newFile('$testPackageLibPath/core/logger.dart', r'''
class Logger {}
''');
    await expectLints(r'''
import [!'package:test/features/auth/presentation/login_page.dart'!];

LoginPage? page;
''', path: 'features/auth/domain/navigation.dart');
  }

  Future<void> test_reportsDataImportingPresentation() async {
    newFile('$testPackageLibPath/features/auth/data/auth_api.dart', r'''
class AuthApi {}
''');
    newFile('$testPackageLibPath/features/auth/domain/user.dart', r'''
class User {}
''');
    newFile(
      '$testPackageLibPath/features/auth/presentation/login_page.dart',
      r'''
class LoginPage {}
''',
    );
    newFile('$testPackageLibPath/core/logger.dart', r'''
class Logger {}
''');
    await expectLints(r'''
import [!'../presentation/login_page.dart'!];

LoginPage? page;
''', path: 'features/auth/data/session_store.dart');
  }

  Future<void> test_allowsDataImportingDomain() async {
    newFile('$testPackageLibPath/features/auth/data/auth_api.dart', r'''
class AuthApi {}
''');
    newFile('$testPackageLibPath/features/auth/domain/user.dart', r'''
class User {}
''');
    newFile(
      '$testPackageLibPath/features/auth/presentation/login_page.dart',
      r'''
class LoginPage {}
''',
    );
    newFile('$testPackageLibPath/core/logger.dart', r'''
class Logger {}
''');
    await expectNoLints(r'''
import '../domain/user.dart';

User? user;
''', path: 'features/auth/data/user_dto.dart');
  }

  Future<void> test_allowsPresentationImportingDomainAndData() async {
    newFile('$testPackageLibPath/features/auth/data/auth_api.dart', r'''
class AuthApi {}
''');
    newFile('$testPackageLibPath/features/auth/domain/user.dart', r'''
class User {}
''');
    newFile(
      '$testPackageLibPath/features/auth/presentation/login_page.dart',
      r'''
class LoginPage {}
''',
    );
    newFile('$testPackageLibPath/core/logger.dart', r'''
class Logger {}
''');
    await expectNoLints(r'''
import '../data/auth_api.dart';
import '../domain/user.dart';

User? user;
AuthApi? api;
''', path: 'features/auth/presentation/login_controller.dart');
  }

  Future<void> test_allowsDomainImportingSharedCode() async {
    newFile('$testPackageLibPath/features/auth/data/auth_api.dart', r'''
class AuthApi {}
''');
    newFile('$testPackageLibPath/features/auth/domain/user.dart', r'''
class User {}
''');
    newFile(
      '$testPackageLibPath/features/auth/presentation/login_page.dart',
      r'''
class LoginPage {}
''',
    );
    newFile('$testPackageLibPath/core/logger.dart', r'''
class Logger {}
''');
    await expectNoLints(r'''
import '../../../core/logger.dart';
import 'user.dart';

Logger? logger;
User? user;
''', path: 'features/auth/domain/sign_out.dart');
  }

  Future<void> test_ignoresFilesOutsideLayers() async {
    newFile('$testPackageLibPath/features/auth/data/auth_api.dart', r'''
class AuthApi {}
''');
    newFile('$testPackageLibPath/features/auth/domain/user.dart', r'''
class User {}
''');
    newFile(
      '$testPackageLibPath/features/auth/presentation/login_page.dart',
      r'''
class LoginPage {}
''',
    );
    newFile('$testPackageLibPath/core/logger.dart', r'''
class Logger {}
''');
    await expectNoLints(r'''
import 'features/auth/data/auth_api.dart';
import 'features/auth/presentation/login_page.dart';

AuthApi? api;
LoginPage? page;
''', path: 'injection.dart');
  }
}
