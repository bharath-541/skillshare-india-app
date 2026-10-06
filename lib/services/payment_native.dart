import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

import 'api_service.dart';

Future<Map<String, dynamic>> openPayment(Map<String, dynamic> options) async {
  if (defaultTargetPlatform != TargetPlatform.android &&
      defaultTargetPlatform != TargetPlatform.iOS) {
    throw const ApiException(
      'Use the Android/iOS app or the web app for Razorpay checkout.',
    );
  }
  final gateway = Razorpay();
  final result = Completer<Map<String, dynamic>>();
  gateway.on(Razorpay.EVENT_PAYMENT_SUCCESS, (PaymentSuccessResponse response) {
    if (!result.isCompleted) {
      result.complete({
        'orderId': response.orderId,
        'paymentId': response.paymentId,
        'signature': response.signature,
      });
    }
  });
  gateway.on(Razorpay.EVENT_PAYMENT_ERROR, (PaymentFailureResponse response) {
    if (!result.isCompleted) {
      result.completeError(
        ApiException(
          response.code == Razorpay.PAYMENT_CANCELLED
              ? 'Checkout cancelled. Your membership has not changed.'
              : 'Payment failed. Try again or check the payment status.',
        ),
      );
    }
  });
  gateway.on(Razorpay.EVENT_EXTERNAL_WALLET, (ExternalWalletResponse response) {
    if (!result.isCompleted) {
      result.completeError(
        const ApiException(
          'Check the payment status after completing the wallet payment.',
        ),
      );
    }
  });
  try {
    gateway.open(options);
    return await result.future;
  } finally {
    gateway.clear();
  }
}
