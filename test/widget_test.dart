import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// Đảm bảo tên package khớp với tên dự án của bạn (xem trong pubspec.yaml)
// Nếu tên dự án không phải là flutter_api_app, hãy sửa lại dòng này
import 'package:flutter_api_app/main.dart';

void main() {
  testWidgets('Login screen smoke test', (WidgetTester tester) async {
    // 1. Build ứng dụng
    await tester.pumpWidget(MyApp());

    // 2. Kiểm tra xem các thành phần của màn hình Login có hiện ra không

    // Tìm tiêu đề "Hệ Thống Tư Vấn Học Tập"
    expect(find.text('Hệ Thống Tư Vấn Học Tập'), findsOneWidget);

    // Tìm nút "ĐĂNG NHẬP"
    expect(find.text('ĐĂNG NHẬP'), findsOneWidget);

    // Đảm bảo KHÔNG tìm thấy số "0" (của app cũ)
    expect(find.text('0'), findsNothing);
  });
}