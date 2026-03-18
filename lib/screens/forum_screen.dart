import 'package:flutter/material.dart';

class ForumScreen extends StatefulWidget {
  const ForumScreen({super.key});

  @override
  State<ForumScreen> createState() => _ForumScreenState();
}

class _ForumScreenState extends State<ForumScreen> {
  // Danh sách các danh mục (Tags)
  final List<String> _categories = [
    'Tất cả',
    'Thảo luận chung',
    'Thông báo',
    'Hỏi đáp',
    'Chia sẻ',
    'Cập nhật'
  ];

  int _selectedIndex = 0;

  // Dữ liệu mẫu (Dummy data) cho các bài viết giống trong ảnh
  final List<Map<String, dynamic>> _posts = [
    {
      'author': 'Nguyễn Văn A',
      'avatar': 'https://i.pravatar.cc/150?img=11',
      'time': '2 giờ trước',
      'title': 'Trải nghiệm tính năng mới của ứng dụng',
      'content': 'Mọi người đã thử tính năng Dark Mode mới cập nhật chưa? Cá nhân mình thấy rất dịu mắt khi sử dụng vào ban đêm. Tuy nhiên phần icon có vẻ chưa được rõ ràng lắm...',
      'likes': 124,
      'comments': 32,
      'tags': ['#Thảo_luận', '#Cập_nhật']
    },
    {
      'author': 'Trần Thị B',
      'avatar': 'https://i.pravatar.cc/150?img=5',
      'time': '5 giờ trước',
      'title': 'Hướng dẫn fix lỗi không thể đăng nhập',
      'content': 'Sáng nay có một số bạn gặp tình trạng loading mãi không vào được app. Mọi người thử clear cache hoặc update lên version 1.2.0 trên Store nhé. Mình đã làm và thành công!',
      'likes': 89,
      'comments': 15,
      'tags': ['#Hỏi_đáp', '#Hướng_dẫn']
    },
    {
      'author': 'Admin',
      'avatar': 'https://i.pravatar.cc/150?img=8',
      'time': '1 ngày trước',
      'title': '🎉 Sự kiện: Chào mừng 10.000 thành viên!',
      'content': 'Cảm ơn tất cả mọi người đã đồng hành cùng cộng đồng chúng ta. Để ăn mừng cột mốc này, ban quản trị sẽ tổ chức một minigame với nhiều phần quà hấp dẫn...',
      'likes': 456,
      'comments': 128,
      'tags': ['#Thông_báo', '#Event']
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text(
          'Cộng đồng',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_none),
            onPressed: () {},
          ),
        ],
      ),
      body: Column(
        children: [
          // 1. Thanh tìm kiếm (Search Bar)
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Tìm kiếm bài viết, thảo luận...',
                prefixIcon: const Icon(Icons.search, color: Colors.grey),
                filled: true,
                fillColor: Colors.grey[200],
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),

          // 2. Thanh Danh mục (Categories / Tags) nằm ngang
          Container(
            color: Colors.white,
            padding: const EdgeInsets.only(bottom: 8.0),
            child: SizedBox(
              height: 40,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12.0),
                itemCount: _categories.length,
                itemBuilder: (context, index) {
                  final isSelected = _selectedIndex == index;
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4.0),
                    child: ChoiceChip(
                      label: Text(_categories[index]),
                      selected: isSelected,
                      onSelected: (bool selected) {
                        setState(() {
                          _selectedIndex = index;
                        });
                      },
                      selectedColor: Theme.of(context).primaryColor,
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.white : Colors.black87,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                      backgroundColor: Colors.grey[200],
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: BorderSide.none,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          // 3. Danh sách bài viết (Post List)
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12.0),
              itemCount: _posts.length,
              itemBuilder: (context, index) {
                final post = _posts[index];
                return _buildPostCard(post);
              },
            ),
          ),
        ],
      ),
      // Nút Tạo bài viết
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          // Xử lý chuyển sang trang tạo bài viết
        },
        backgroundColor: Theme.of(context).primaryColor,
        tooltip: 'Tạo bài viết',
        child: const Icon(Icons.edit, color: Colors.white),
      ),
    );
  }

  // Widget hiển thị từng bài viết
  Widget _buildPostCard(Map<String, dynamic> post) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16.0),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16.0),
        side: BorderSide(color: Colors.grey.shade300, width: 1),
      ),
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: Avatar, Tên, Thời gian
            Row(
              children: [
                CircleAvatar(
                  backgroundImage: NetworkImage(post['avatar']),
                  radius: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        post['author'],
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      Text(
                        post['time'],
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.more_vert, color: Colors.grey),
                  onPressed: () {},
                )
              ],
            ),
            const SizedBox(height: 12),

            // Tiêu đề
            Text(
              post['title'],
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 8),

            // Tags
            Wrap(
              spacing: 8.0,
              children: (post['tags'] as List<String>).map((tag) {
                return Text(
                  tag,
                  style: TextStyle(
                    color: Theme.of(context).primaryColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 8),

            // Nội dung bài viết
            Text(
              post['content'],
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.grey[800],
                fontSize: 14,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),

            // Đường kẻ ngang
            Divider(color: Colors.grey[200], height: 1),
            const SizedBox(height: 4),

            // Footer: Nút Like, Comment, Share
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    _buildActionButton(Icons.thumb_up_alt_outlined, post['likes'].toString()),
                    const SizedBox(width: 16),
                    _buildActionButton(Icons.chat_bubble_outline, post['comments'].toString()),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.share_outlined, color: Colors.grey, size: 20),
                  onPressed: () {},
                )
              ],
            )
          ],
        ),
      ),
    );
  }

  // Nút hành động (Like, Comment)
  Widget _buildActionButton(IconData icon, String count) {
    return InkWell(
      onTap: () {},
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8.0),
        child: Row(
          children: [
            Icon(icon, color: Colors.grey[600], size: 20),
            const SizedBox(width: 6),
            Text(
              count,
              style: TextStyle(color: Colors.grey[600], fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }
}