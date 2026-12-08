import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/dashboard_model.dart';
import '../../models/user_model.dart';
import '../../providers/dashboard_provider.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_typography.dart';
import '../../utils/constants.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  static const _periods = ['7d', '30d', '90d'];
  String _period = '30d';

  Future<void> _refresh() async {
    ref.invalidate(dashboardProvider(_period));
    await ref.read(dashboardProvider(_period).future);
  }

  @override
  Widget build(BuildContext context) {
    final dashboardAsync = ref.watch(dashboardProvider(_period));

    return Scaffold(
      appBar: AppBar(
        title: Text('Dashboard Kreator', style: AppTypography.subheading),
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _refresh,
        child: dashboardAsync.when(
          loading: () => ListView(
            children: const [
              SizedBox(height: 120),
              Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                ),
              ),
            ],
          ),
          error: (error, _) => ListView(
            children: [
              const SizedBox(height: 80),
              Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Text(
                      error.toString(),
                      textAlign: TextAlign.center,
                      style: AppTypography.bodyRegular,
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: _refresh,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            ],
          ),
          data: (dashboard) => ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              _buildPeriodSelector(),
              const SizedBox(height: 16),
              if (dashboard.profile != null)
                _buildProfileHeader(dashboard.profile!),
              const SizedBox(height: 16),
              _buildKpiGrid(dashboard.summary),
              const SizedBox(height: 20),
              _buildSectionTitle('Aktivitas & Pertumbuhan'),
              const SizedBox(height: 10),
              _buildTimelineCard(dashboard.timeline),
              const SizedBox(height: 16),
              _buildEngagementBreakdown(dashboard.timeline),
              const SizedBox(height: 20),
              _buildSectionTitle('Indeks Kualitas 4 Pilar'),
              const SizedBox(height: 10),
              _buildPillarsCard(dashboard.critiquePillars),
              const SizedBox(height: 20),
              _buildSectionTitle('Karya Terbaik'),
              const SizedBox(height: 10),
              _buildTopPhotos(dashboard.topPhotos),
              const SizedBox(height: 20),
              _buildSectionTitle('Masukan Terbaru'),
              const SizedBox(height: 10),
              _buildRecentCritiques(dashboard.recentCritiques),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPeriodSelector() {
    return Row(
      children: [
        Text(
          'Periode',
          style: AppTypography.caption.copyWith(color: AppColors.textMuted),
        ),
        const SizedBox(width: 10),
        ..._periods.map(
          (period) => Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(period.toUpperCase()),
              selected: _period == period,
              onSelected: (_) => setState(() => _period = period),
              selectedColor: AppColors.primary,
              labelStyle: AppTypography.caption.copyWith(
                color: _period == period ? Colors.white : AppColors.textMuted,
                fontWeight: FontWeight.w700,
              ),
              backgroundColor: AppColors.surfaceElevated,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProfileHeader(UserModel profile) {
    final avatarUrl = AppConstants.resolveImageUrl(profile.profilePictureUrl);
    return Row(
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.surfaceSubtle,
            border: Border.all(color: AppColors.surfaceBorder),
            image: avatarUrl.isNotEmpty
                ? DecorationImage(
                    image: CachedNetworkImageProvider(avatarUrl),
                    fit: BoxFit.cover,
                  )
                : null,
          ),
          child: avatarUrl.isEmpty
              ? const Icon(Icons.person_outline_rounded, color: AppColors.textMuted)
              : null,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                profile.fullName?.trim().isNotEmpty == true
                    ? profile.fullName!
                    : profile.username,
                style: AppTypography.subheading.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                '@${profile.username}',
                style: AppTypography.caption.copyWith(color: AppColors.primary),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildKpiGrid(DashboardSummary summary) {
    final items = [
      _KpiData('Karya', summary.totalPosts.toString(), Icons.photo_library_outlined),
      _KpiData('Likes', summary.totalLikes.toString(), Icons.favorite_border_rounded),
      _KpiData('Pengikut', summary.followersCount.toString(), Icons.people_outline_rounded),
      _KpiData('Kritik', summary.totalCritiques.toString(), Icons.rate_review_outlined),
    ];
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 1.7,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surfaceElevated,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.surfaceBorder),
          ),
          child: Row(
            children: [
              Icon(item.icon, size: 20, color: AppColors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      item.value,
                      style: AppTypography.heading.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      item.label,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: AppTypography.subheading.copyWith(fontWeight: FontWeight.w800),
    );
  }

  Widget _buildTimelineCard(List<DashboardTimelineEntry> timeline) {
    final visible = timeline.length > 14
        ? timeline.sublist(timeline.length - 14)
        : timeline;
    var maxValue = 1;
    for (final entry in visible) {
      if (entry.totalEngagement > maxValue) maxValue = entry.totalEngagement;
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration(),
      child: visible.isEmpty
          ? Text(
              'Belum ada aktivitas pada periode ini.',
              style: AppTypography.caption.copyWith(color: AppColors.textFaint),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 130,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (final entry in visible)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: Container(
                              height: 6 + 110 * (entry.totalEngagement / maxValue),
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(4),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      visible.first.date,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textFaint,
                      ),
                    ),
                    Text(
                      visible.last.date,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textFaint,
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }

  Widget _buildEngagementBreakdown(List<DashboardTimelineEntry> timeline) {
    var likes = 0;
    var comments = 0;
    var critiques = 0;
    var followers = 0;
    for (final entry in timeline) {
      likes += entry.likes;
      comments += entry.comments;
      critiques += entry.critiques;
      followers += entry.followers;
    }
    final items = [
      _KpiData('Likes', likes.toString(), Icons.favorite_outline_rounded),
      _KpiData('Komentar', comments.toString(), Icons.chat_bubble_outline_rounded),
      _KpiData('Kritik', critiques.toString(), Icons.fact_check_outlined),
      _KpiData('Follower baru', followers.toString(), Icons.person_add_alt_1_outlined),
    ];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Rincian Interaksi',
            style: AppTypography.bodyMedium.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          ...items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Icon(item.icon, size: 18, color: AppColors.textMuted),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      item.label,
                      style: AppTypography.bodyRegular.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                  Text(
                    item.value,
                    style: AppTypography.bodyMedium.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPillarsCard(CritiquePillars pillars) {
    final items = [
      _PillarData('Komposisi', pillars.composition),
      _PillarData('Pencahayaan', pillars.lighting),
      _PillarData('Warna', pillars.color),
      _PillarData('Konsep', pillars.concept),
    ];
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Rata-rata ${items.isEmpty ? 0 : pillars.totalReviews} ulasan',
            style: AppTypography.caption.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: 12),
          ...items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(item.label, style: AppTypography.bodyRegular),
                      Text(
                        item.score.toStringAsFixed(1),
                        style: AppTypography.bodyMedium.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: (item.score / 5).clamp(0.0, 1.0).toDouble(),
                      minHeight: 6,
                      backgroundColor: AppColors.surfaceSubtle,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopPhotos(List<DashboardTopPhoto> photos) {
    if (photos.isEmpty) {
      return _emptyCard('Belum ada karya untuk ditampilkan.');
    }
    return SizedBox(
      height: 150,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: photos.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final photo = photos[index];
          final url = AppConstants.resolveImageUrl(photo.imageUrl);
          return SizedBox(
            width: 150,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CachedNetworkImage(
                    imageUrl: url,
                    fit: BoxFit.cover,
                    placeholder: (context, _) =>
                        Container(color: AppColors.imagePlaceholder),
                    errorWidget: (context, _, _) =>
                        Container(color: AppColors.imagePlaceholder),
                  ),
                  Container(
                    padding: const EdgeInsets.all(8),
                    alignment: Alignment.bottomLeft,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Colors.black87],
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          photo.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.caption.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '♥ ${photo.likesCount}  💬 ${photo.commentsCount}',
                          style: AppTypography.caption.copyWith(
                            color: Colors.white70,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildRecentCritiques(List<RecentCritique> critiques) {
    if (critiques.isEmpty) {
      return _emptyCard('Belum ada masukan kritik.');
    }
    return Column(
      children: [
        ...critiques.map(
          (critique) => Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: _cardDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        critique.reviewerName,
                        style: AppTypography.bodyMedium.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSubtle,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        critique.overallScore.toStringAsFixed(1),
                        style: AppTypography.caption.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                if (critique.strengths?.trim().isNotEmpty == true) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Kekuatan: ${critique.strengths}',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.success,
                    ),
                  ),
                ],
                if (critique.improvements?.trim().isNotEmpty == true) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Perbaikan: ${critique.improvements}',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.warning,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _emptyCard(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Text(
        message,
        style: AppTypography.caption.copyWith(color: AppColors.textFaint),
      ),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: AppColors.surfaceElevated,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppColors.surfaceBorder),
    );
  }
}

class _KpiData {
  final String label;
  final String value;
  final IconData icon;

  const _KpiData(this.label, this.value, this.icon);
}

class _PillarData {
  final String label;
  final double score;

  const _PillarData(this.label, this.score);
}
