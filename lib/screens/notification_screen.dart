import 'package:flutter/material.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  bool _onlyUnread = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5), // Màu nền xám nhạt
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            const Icon(Icons.school, color: Color(0xFF0056D2)), // Logo giả lập
            const SizedBox(width: 8),
            const Text(
              "LearningPath",
              style: TextStyle(
                color: Color(0xFF0056D2),
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_none, color: Colors.black),
            onPressed: () {},
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header: Title
                const Text(
                  "Notifications",
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 20),

                // Filter & Action Button
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        SizedBox(
                          height: 24,
                          width: 24,
                          child: Checkbox(
                            value: _onlyUnread,
                            onChanged: (val) {
                              setState(() {
                                _onlyUnread = val!;
                              });
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text("Unread", style: TextStyle(fontSize: 16)),
                      ],
                    ),
                    ElevatedButton(
                      onPressed: () {},
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0056D2), // Màu xanh đậm
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text("Mark all as read", style: TextStyle(color: Colors.white)),
                    )
                  ],
                ),
                const SizedBox(height: 20),

                // --- List of Notifications ---
                const NotificationItem(
                  type: NotificationType.course,
                  title: "Course Update",
                  message: "New assignment posted in Advanced ML Course",
                  time: "2h ago",
                  isUnread: true,
                ),
                const SizedBox(height: 12),
                const NotificationItem(
                  type: NotificationType.forum,
                  title: "Forum activity",
                  message: "3 new replies to your ML discussion post",
                  time: "2h ago",
                  isUnread: true,
                ),
                const SizedBox(height: 12),
                const NotificationItem(
                  type: NotificationType.course,
                  title: "Course Update",
                  message: "New assignment posted in Advanced ML Course",
                  time: "2h ago",
                  isUnread: false,
                ),
                const SizedBox(height: 12),
                const NotificationItem(
                  type: NotificationType.course,
                  title: "Course Update",
                  message: "New assignment posted in Advanced ML Course",
                  time: "2h ago",
                  isUnread: false,
                ),

                const SizedBox(height: 24),
                // Footer
                Center(
                  child: TextButton(
                    onPressed: () {},
                    child: const Text("View all notifications", style: TextStyle(color: Colors.black87)),
                  ),
                )
              ],
            ),
          ),
        ),
      ),
      // Giữ lại BottomNavigationBar giống màn hình Home
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Colors.black,
        unselectedItemColor: Colors.grey,
        currentIndex: 0, // Giả lập tab đang chọn
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.bar_chart), label: "Dashboard"),
          BottomNavigationBarItem(icon: Icon(Icons.map_outlined), label: "AI Roadmap"),
          BottomNavigationBarItem(icon: Icon(Icons.book_outlined), label: "Course"),
          BottomNavigationBarItem(icon: Icon(Icons.forum_outlined), label: "Forum"),
        ],
      ),
    );
  }
}

// Enum để xác định loại icon
enum NotificationType { course, forum }

// Widget riêng cho từng thẻ thông báo
class NotificationItem extends StatelessWidget {
  final NotificationType type;
  final String title;
  final String message;
  final String time;
  final bool isUnread;

  const NotificationItem({
    super.key,
    required this.type,
    required this.title,
    required this.message,
    required this.time,
    required this.isUnread,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF0F4F8), // Màu nền xanh xám nhạt
        borderRadius: BorderRadius.circular(8),
        // Hiệu ứng viền xanh bên trái nếu là Unread (như trong hình item 1 & 2)
        border: isUnread
            ? const Border(left: BorderSide(color: Color(0xFF0056D2), width: 4))
            : null,
      ),
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Icon
          Icon(
            type == NotificationType.course ? Icons.menu_book_outlined : Icons.chat_bubble_outline,
            size: 20,
            color: Colors.black87,
          ),
          const SizedBox(width: 12),

          // Content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    Text(
                      time,
                      style: const TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  style: const TextStyle(color: Colors.black87, fontSize: 14),
                ),
              ],
            ),
          ),

          // Menu Icon nhỏ bên phải (3 gạch ngang nhỏ)
          const SizedBox(width: 8),
          const Icon(Icons.sort, size: 16, color: Colors.grey),
        ],
      ),
    );
  }
}