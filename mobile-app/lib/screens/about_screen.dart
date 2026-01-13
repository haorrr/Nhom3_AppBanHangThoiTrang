// lib/screens/about_screen.dart
import 'package:flutter/material.dart';
import '../utils/constants.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:
          AppColors.background, // Nền trắng/sáng cho trang giới thiệu
      body: CustomScrollView(
        slivers: [
          // 1. App Bar
          SliverAppBar(
            title: const Text('Về Chúng Tôi'),
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            pinned: true,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => Navigator.pop(context),
            ),
          ),

          // 2. Body Content
          SliverList(
            delegate: SliverChildListDelegate([
              // Hero Section (Giới thiệu, UX tốt)
              _buildHeroSection(context),

              // Our Story Section (Tập trung vào câu chuyện)
              _buildStorySection(),

              // Core Values Section (Grid view)
              _buildCoreValuesSection(),

              // Vision & Mission Section (Tông màu tối nổi bật)
              _buildVisionMissionSection(),

              // Team Section
              _buildTeamSection(),

              // CTA Section
              _buildCTASection(context),

              // Padding cho Bottom
              const SizedBox(height: AppSpacing.xxl),
            ]),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroSection(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
      color: AppColors.backgroundGray,
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Text(
              'Nơi Phong Cách Gặp Gỡ Chất Lượng.',
              style: TextStyle(
                fontSize: AppFontSizes.title,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
                height: 1.2,
              ),
              textAlign: TextAlign.center,
            ),
          ),

          const SizedBox(height: AppSpacing.md),

          const Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Text(
              'Thương hiệu thời trang hàng đầu Việt Nam, cam kết về chất lượng và xu hướng mới nhất.',
              style: TextStyle(
                fontSize: AppFontSizes.md,
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ),

          const SizedBox(height: AppSpacing.lg),

          // Hình ảnh lớn về thời trang
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.network(
              'https://images.unsplash.com/photo-1543163521-1bf539c55dd9?q=80&w=800',
              fit: BoxFit.cover,
              height: 250,
              width: MediaQuery.of(context).size.width * 0.9,
              errorBuilder: (context, error, stackTrace) => Container(
                height: 250,
                color: AppColors.border,
                child: const Icon(Icons.image_not_supported, size: 40),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStorySection() {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Câu Chuyện Về Thương Hiệu',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const Text(
            'Thành lập từ 2023, Thời Trang XYZ ra đời từ niềm đam mê tạo ra những bộ trang phục không chỉ đẹp mà còn phản ánh đúng cá tính người mặc. Chúng tôi tin rằng thời trang là một hình thức tự biểu hiện, và mỗi sản phẩm đều được chế tác tỉ mỉ.',
            style: TextStyle(
              fontSize: AppFontSizes.md,
              color: AppColors.textSecondary,
              height: 1.6,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // Statistics
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatistic('5+', 'Cửa hàng'),
              _buildStatistic('10K+', 'Khách hàng'),
              _buildStatistic('500+', 'Sản phẩm'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatistic(String number, String label) {
    return Column(
      children: [
        Text(
          number,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildCoreValuesSection() {
    final coreValues = [
      {
        'icon': Icons.verified_outlined,
        'title': 'Chất Lượng Tinh Hoa',
      },
      {
        'icon': Icons.lightbulb_outline,
        'title': 'Sáng Tạo Đột Phá',
      },
      {
        'icon': Icons.person_outline,
        'title': 'Trải Nghiệm Khách Hàng',
      },
      {
        'icon': Icons.eco_outlined,
        'title': 'Phát Triển Bền Vững',
      },
    ];

    return Container(
      color: AppColors.backgroundGray,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Giá Trị Cốt Lõi',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: AppSpacing.md,
              mainAxisSpacing: AppSpacing.md,
              childAspectRatio: 1.8, // Tăng tỷ lệ cho card mỏng hơn
            ),
            itemCount: coreValues.length,
            itemBuilder: (context, index) {
              final value = coreValues[index];
              return Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Icon(
                      value['icon'] as IconData,
                      size: 32,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        value['title'] as String,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildVisionMissionSection() {
    return Container(
      color: AppColors.primaryDark, // Màu đen tuyền nổi bật
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Tầm Nhìn & Sứ Mệnh',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          _buildMissionItem(
            Icons.visibility,
            'Tầm Nhìn',
            'Trở thành thương hiệu thời trang hàng đầu Việt Nam, đi đầu trong việc kết hợp giữa thời trang và tính bền vững.',
          ),
          const SizedBox(height: AppSpacing.lg),
          _buildMissionItem(
            Icons.flag,
            'Sứ Mệnh',
            'Cung cấp các sản phẩm thời trang chất lượng, phù hợp với văn hóa và thị hiếu người Việt Nam.',
          ),
        ],
      ),
    );
  }

  Widget _buildMissionItem(IconData icon, String title, String description) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 24, color: AppColors.warning),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                description,
                style: const TextStyle(
                  fontSize: 14,
                  color: Colors.white70,
                  height: 1.6,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTeamSection() {
    final teamMembers = [
      {
        'name': 'Nguyễn Thị Minh',
        'position': 'Giám đốc Sáng tạo',
        'image':
            'https://images.unsplash.com/photo-1494790108377-be9c29b29330?q=80&w=150',
      },
      {
        'name': 'Trần Văn Hùng',
        'position': 'Quản lý Sản phẩm',
        'image':
            'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?q=80&w=150',
      },
      {
        'name': 'Lê Thanh Hà',
        'position': 'Giám đốc Marketing',
        'image':
            'https://images.unsplash.com/photo-1438761681033-6461ffad8d80?q=80&w=150',
      },
    ];

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Gương Mặt Đội Ngũ',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            height: 200,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: teamMembers.length,
              itemBuilder: (context, index) {
                final member = teamMembers[index];
                return _buildTeamMemberCard(member);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTeamMemberCard(Map<String, String> member) {
    return Container(
      width: 150,
      margin: const EdgeInsets.only(right: AppSpacing.md),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(12),
              topRight: Radius.circular(12),
            ),
            child: Image.network(
              member['image'] as String,
              width: 150,
              height: 100,
              fit: BoxFit.cover,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Column(
              children: [
                Text(
                  member['name'] as String,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                  textAlign: TextAlign.center,
                ),
                Text(
                  member['position'] as String,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCTASection(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        children: [
          const Text(
            'Sẵn Sàng Trải Nghiệm Phong Cách Mới?',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.of(context).pushNamed('/products'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(25),
                ),
              ),
              child: const Text(
                'Khám Phá Bộ Sưu Tập',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
