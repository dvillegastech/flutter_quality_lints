import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quality_playground/app.dart';
import 'package:quality_playground/core/network/api_client.dart';
import 'package:quality_playground/features/auth/data/datasources/auth_api.dart';
import 'package:quality_playground/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:quality_playground/features/auth/domain/usecases/sign_in.dart';
import 'package:quality_playground/features/cart/domain/services/checkout_service.dart';
import 'package:quality_playground/features/cart/presentation/controllers/cart_controller.dart';
import 'package:quality_playground/features/catalog/data/datasources/product_api.dart';
import 'package:quality_playground/features/catalog/data/repositories/product_repository_impl.dart';
import 'package:quality_playground/features/catalog/domain/usecases/get_products.dart';
import 'package:quality_playground/injection.dart';

Dependencies testDependencies() {
  final client = ApiClient(
    baseUrl: 'https://api.test',
    apiKey: 'test',
    latency: Duration.zero,
  );
  return Dependencies(
    signIn: SignIn(AuthRepositoryImpl(AuthApi(client))),
    getProducts: GetProducts(ProductRepositoryImpl(ProductApi(client))),
    cart: CartController(),
    checkout: const CheckoutService(),
  );
}

Future<void> signIn(WidgetTester tester, {String password = 'flutter'}) async {
  await tester.pumpWidget(ShopApp(dependencies: testDependencies()));
  await tester.pump();
  await tester.enterText(find.byType(TextField).last, password);
  await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the email of the last session is pre-filled', (tester) async {
    await tester.pumpWidget(ShopApp(dependencies: testDependencies()));
    await tester.pump();
    expect(find.text('ada@example.com'), findsOneWidget);
  });

  testWidgets('a wrong password shows an error', (tester) async {
    await signIn(tester, password: 'wrong');
    expect(find.textContaining('Wrong email or password'), findsOneWidget);
    expect(find.text('Catalog'), findsNothing);
  });

  testWidgets('sign in, add a product to the cart and pay', (tester) async {
    await signIn(tester);
    expect(find.text('Hello, ada'), findsOneWidget);
    expect(find.text('Mechanical keyboard'), findsOneWidget);
    // Out of stock products go last and can't be added.
    expect(
      tester.getTopLeft(find.text('USB-C dock')).dy,
      greaterThan(tester.getTopLeft(find.text('Webcam')).dy),
    );

    await tester.tap(find.byTooltip('Add Mechanical keyboard to the cart'));
    await tester.pump();
    expect(
      find.descendant(of: find.byType(Badge), matching: find.text('1')),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('Open the cart'));
    await tester.pumpAndSettle();
    expect(find.text('Total: 107,69 €'), findsOneWidget);

    await tester.tap(find.text('Pay'));
    await tester.pump();
    expect(find.text('Order placed'), findsOneWidget);
    expect(find.text('Your cart is empty'), findsOneWidget);
  });

  testWidgets('the search field filters the catalog', (tester) async {
    await signIn(tester);
    await tester.enterText(find.byType(TextField), 'web');
    await tester.pumpAndSettle(const Duration(milliseconds: 300));
    expect(find.text('Webcam'), findsOneWidget);
    expect(find.text('Wireless mouse'), findsNothing);
  });
}
