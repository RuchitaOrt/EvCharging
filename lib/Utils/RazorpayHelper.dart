// // razorpay_helper.dart
// import 'package:HyCharge/Provider/PaymentProvider.dart';
// import 'package:HyCharge/Provider/WalletProvider.dart';
// import 'package:HyCharge/Request/AddWalletRequest.dart';
// import 'package:HyCharge/Screens/PaymentSuccessfulscreen.dart';
// import 'package:HyCharge/Utils/AuthStorage.dart';
// import 'package:HyCharge/main.dart';
// import 'package:provider/provider.dart';
// import 'package:razorpay_flutter/razorpay_flutter.dart';
// import 'package:flutter/material.dart';

// class RazorpayHelper {
//   late Razorpay _razorpay;

//   RazorpayHelper() {
//     _razorpay = Razorpay();
//     _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
//     _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
//     _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
//   }
//   String? amountValue;
//   void openPaymentGateway(
//       {required int amount,
//       required String key,
//       required String orderID,
//       required String currency}) {
//     var options = {
//       'key': key, // replace with your key
//       'amount': amount, // in paise
//       'name': 'EV Charging',
//       'description': 'Add Credits',
//       'order_id': orderID,
//       'currency': currency,
//       'prefill': {'contact': '', 'email': ''},
//     };
//     amountValue = amount.toString();
//     try {
//       // _razorpay.open(options);
//       final provider = routeGlobalKey.currentContext!.read<PaymentProvider>();
//       final order = provider.order;

//       if (order != null) {
//         _razorpay.open(options);
//       }
//     } catch (e) {
//       debugPrint('Error: $e');
//     }
//   }

//   Future<void> _handlePaymentSuccess(PaymentSuccessResponse response) async {
//     debugPrint('Payment Success: ${response.paymentId}');
//     // print("PAYMENT RESPONSE");
//     // print(response);
//     // print("Hello Signature: ${response.signature ?? "xyz"}");

//     // print("PgID: ${response.paymentId ?? "abc"}");
//     // print("PgID: ${response.orderId ?? "orderid"}");

//     final provider = routeGlobalKey.currentContext!.read<PaymentProvider>();

//     final verifyResponse = await provider.verifyRazorpayPayment(
//       routeGlobalKey.currentContext!,
//       orderId: response.orderId ?? "",
//       paymentId: response.paymentId ?? "",
//       signature:response.signature ?? "",
//     );

//     if (verifyResponse?.success == true &&
//         verifyResponse?.data?.status == "ok") {
//       debugPrint("✅ Payment verified");
//       final userId = await AuthStorage.getUserId();
//       final provider = routeGlobalKey.currentContext!.read<WalletProvider>();
//       provider.addCredits(
//         routeGlobalKey.currentContext!,
//         AddWalletRequest(
//           userId: userId!,
//           currency: "INR",
//           orderId: response.orderId ?? "",
//           paymentId: response.paymentId ?? "",
//           paymentSignature: response.signature ?? "",
//           amount: double.parse(amountValue!),
//         ),
//       );
//   //      if (!context.mounted) return;

//   // Navigator.of(context).push(
//   //   MaterialPageRoute(
//   //     builder: (_) => const PaymentSuccessfulScreen(),
//   //   ),
//   // );
//     } else {
//       debugPrint("❌ Verification failed");
//     }
//   }

//   void _handlePaymentError(PaymentFailureResponse response) {
//     debugPrint('Payment Failed: ${response.code} | ${response.message}');
//   }

//   void _handleExternalWallet(ExternalWalletResponse response) {
//     debugPrint('External Wallet: ${response.walletName}');
//   }

//   void dispose() {
//     _razorpay.clear();
//   }
// }

import 'package:HyCharge/Provider/PaymentProvider.dart';
import 'package:HyCharge/Provider/WalletProvider.dart';
import 'package:HyCharge/Request/AddWalletRequest.dart';
import 'package:HyCharge/Utils/AuthStorage.dart';
import 'package:HyCharge/main.dart';
import 'package:provider/provider.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:flutter/material.dart';

class RazorpayHelper {
  late Razorpay _razorpay;

  String? amountValue;
  bool _isProcessing = false;

  RazorpayHelper() {
    _razorpay = Razorpay();

    _razorpay.on(
      Razorpay.EVENT_PAYMENT_SUCCESS,
      _handlePaymentSuccess,
    );

    _razorpay.on(
      Razorpay.EVENT_PAYMENT_ERROR,
      _handlePaymentError,
    );

    _razorpay.on(
      Razorpay.EVENT_EXTERNAL_WALLET,
      _handleExternalWallet,
    );
  }

  void openPaymentGateway({
    required int amount,
    required String key,
    required String orderID,
    required String currency,
  }) {
    final options = {
      'key': key,
      'amount': amount,
      'name': 'EV Charging',
      'description': 'Add Credits',
      'order_id': orderID,
      'currency': currency,
      'prefill': {
        'contact': '',
        'email': '',
      },
    };

    amountValue = amount.toString();
    _isProcessing = false;

    try {
      final context = routeGlobalKey.currentContext;

      if (context == null) {
        debugPrint('Context is null');
        return;
      }

      final provider = context.read<PaymentProvider>();
      final order = provider.order;

      if (order != null) {
        _razorpay.open(options);
      } else {
        debugPrint('Razorpay order not found');
      }
    } catch (e) {
      debugPrint('Payment Gateway Error: $e');
    }
  }

  // FIXED: Razorpay sends only ONE argument
  Future<void> _handlePaymentSuccess(
    PaymentSuccessResponse response,
  ) async {
    if (_isProcessing) return;
    _isProcessing = true;

    debugPrint('Payment Success: ${response.paymentId}');

    try {
      final context = routeGlobalKey.currentContext;

      if (context == null) {
        debugPrint('Context is null');
        return;
      }

      final provider = context.read<PaymentProvider>();

      final verifyResponse =
          await provider.verifyRazorpayPayment(
        context,
        orderId: response.orderId ?? '',
        paymentId: response.paymentId ?? '',
        signature: response.signature ?? '',
      );

      if (verifyResponse?.success == true &&
          verifyResponse?.data?.status == 'ok') {
        debugPrint('Payment verified successfully');

        final userId = await AuthStorage.getUserId();

        if (userId == null || amountValue == null) {
          debugPrint('User ID or amount is missing');
          return;
        }

        final walletProvider = context.read<WalletProvider>();

        await walletProvider.addCredits(
          context,
          AddWalletRequest(
            userId: userId,
            currency: 'INR',
            orderId: response.orderId ?? '',
            paymentId: response.paymentId ?? '',
            paymentSignature: response.signature ?? '',
            amount: double.parse(amountValue!),
          ),
        );

        debugPrint('Wallet credits added successfully');
      } else {
        debugPrint('Payment verification failed');
      }
    } catch (e, stackTrace) {
      debugPrint('Payment Success Handler Error: $e');
      debugPrint('$stackTrace');
    } finally {
      _isProcessing = false;
    }
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    debugPrint(
      'Payment Failed: ${response.code} | ${response.message}',
    );
    _isProcessing = false;
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    debugPrint('External Wallet: ${response.walletName}');
  }

  void dispose() {
    _razorpay.clear();
  }
}
