import 'dart:js_interop';

import 'api_service.dart';

@JS('skillshareCheckout')
external JSPromise<JSAny?> _checkout(JSAny? options);

Future<Map<String, dynamic>> openPayment(Map<String, dynamic> options) async {
  try {
    final result = (await _checkout(options.jsify()).toDart).dartify();
    final data = Map<String, dynamic>.from(result as Map);
    return {
      'orderId': data['razorpay_order_id'],
      'paymentId': data['razorpay_payment_id'],
      'signature': data['razorpay_signature'],
    };
  } catch (e) {
    throw ApiException(
      e.toString().contains('cancelled')
          ? 'Checkout cancelled. Your membership has not changed.'
          : 'Checkout could not finish. Check your connection or payment status.',
    );
  }
}
