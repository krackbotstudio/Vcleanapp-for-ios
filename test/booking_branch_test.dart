import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:vclean_laundry/account_data.dart';
import 'package:vclean_laundry/auth.dart';
import 'package:vclean_laundry/booking_screen.dart';
import 'package:vclean_laundry/brand_api.dart';
import 'package:vclean_laundry/customer_api.dart';
import 'package:vclean_laundry/domain.dart';

void main() {
  const branches = [
    Branch('b1', 'Ghatkopar'),
    Branch('b2', 'Jagathy'),
    Branch('b3', 'Puttur'),
  ];
  const session = CustomerSession(
    'tok-1',
    CustomerProfile(id: 'c1', phone: '9876543210', name: 'Karthik'),
  );
  const addressMap = {
    'id': 'a1',
    'userId': 'c1',
    'label': 'Office',
    'addressLine': '105, tivon park, mumbai',
    'pincode': '400070',
  };
  final address = SavedAddress(addressMap);

  AccountApi makeApi(List<Map<String, dynamic>> serving) {
    final client = MockClient((req) async {
      if (req.url.path.endsWith('/branding/public/vclean-laundry')) {
        return http.Response(
          jsonEncode({
            'brandId': AppConfig.brandId,
            'name': 'Vclean laundry',
            'branches': [
              {'id': 'b1', 'name': 'Ghatkopar', 'brandId': AppConfig.brandId},
              {'id': 'b2', 'name': 'Jagathy', 'brandId': AppConfig.brandId},
              {'id': 'b3', 'name': 'Puttur', 'brandId': AppConfig.brandId},
            ],
          }),
          200,
        );
      }
      if (req.url.path.endsWith('/serviceability/branches')) {
        return http.Response(jsonEncode({'branches': serving}), 200);
      }
      if (req.url.path.endsWith('/addresses')) {
        return http.Response(jsonEncode([addressMap]), 200);
      }
      return http.Response('{}', 200);
    });
    return AccountApi(CustomerApi(client));
  }

  testWidgets('auto-advances when only one branch serves the location', (
    tester,
  ) async {
    final api = makeApi([
      {'id': 'b1', 'name': 'Ghatkopar', 'brandId': AppConfig.brandId},
    ]);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BookingScreen(
            bookings: PreviewBookings(),
            branches: branches,
            initialDate: DateTime(2026, 12, 6),
            initialWindow: '12 PM – 3 PM',
            initialAddress: address,
            initialAddressId: address.id,
            session: session,
            api: api,
            onSaved: () {},
            onCancel: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Confirm pickup'), findsOneWidget);
    expect(find.text('Ghatkopar (Serving your area)'), findsOneWidget);
    expect(find.text('Select branch'), findsNothing);
  });

  testWidgets('shows only serving branches when multiple serve the location', (
    tester,
  ) async {
    final api = makeApi([
      {'id': 'b1', 'name': 'Ghatkopar', 'brandId': AppConfig.brandId},
      {'id': 'b2', 'name': 'Jagathy', 'brandId': AppConfig.brandId},
    ]);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BookingScreen(
            bookings: PreviewBookings(),
            branches: branches,
            initialDate: DateTime(2026, 12, 6),
            initialWindow: '12 PM – 3 PM',
            initialAddress: address,
            initialAddressId: address.id,
            session: session,
            api: api,
            onSaved: () {},
            onCancel: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Select branch'), findsOneWidget);
    expect(find.text('Ghatkopar'), findsOneWidget);
    expect(find.text('Jagathy'), findsOneWidget);
    expect(find.text('Puttur'), findsNothing);
  });
}
