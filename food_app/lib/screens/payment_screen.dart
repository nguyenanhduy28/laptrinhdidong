import 'package:flutter/material.dart';

class PaymentScreen extends StatelessWidget {
  final double amount;
  final Function() onPaymentSuccess;

  const PaymentScreen({super.key, required this.amount, required this.onPaymentSuccess});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFA50064), // Màu hồng Momo
      appBar: AppBar(
        title: const Text("Thanh Toán Momo (Fake)"),
        backgroundColor: const Color(0xFFA50064),
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.qr_code_2, size: 200, color: Colors.white), // Giả mã QR
            const SizedBox(height: 20),
            const Text(
              "Quét mã để thanh toán",
              style: TextStyle(color: Colors.white, fontSize: 18),
            ),
            const SizedBox(height: 10),
            Text(
              "${amount.toStringAsFixed(0)}đ",
              style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 40),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFFA50064),
                padding: const EdgeInsets.symmetric(horizontal: 50, vertical: 15),
              ),
              onPressed: () {
                // Giả vờ xử lý 2 giây
                showDialog(
                  context: context,
                  builder: (c) => const Center(child: CircularProgressIndicator(color: Colors.white)),
                );

                Future.delayed(const Duration(seconds: 2), () {
                  Navigator.pop(context); // Tắt loading
                  Navigator.pop(context); // Tắt màn hình thanh toán
                  onPaymentSuccess(); // Gọi hàm báo thành công
                });
              },
              child: const Text("XÁC NHẬN THANH TOÁN NGAY", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            )
          ],
        ),
      ),
    );
  }
}