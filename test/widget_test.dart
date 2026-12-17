import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:picflow_mobile/main.dart';
import 'package:picflow_mobile/models/app_notification.dart';
import 'package:picflow_mobile/models/category_model.dart';
import 'package:picflow_mobile/models/comment_model.dart';
import 'package:picflow_mobile/models/critique_model.dart';
import 'package:picflow_mobile/models/photo_model.dart';
import 'package:picflow_mobile/models/user_model.dart';
import 'package:picflow_mobile/providers/auth_provider.dart';
import 'package:picflow_mobile/providers/categories_provider.dart';
import 'package:picflow_mobile/providers/comments_provider.dart';
import 'package:picflow_mobile/providers/critiques_provider.dart';
import 'package:picflow_mobile/providers/feed_provider.dart';
import 'package:picflow_mobile/providers/notifications_provider.dart';
import 'package:picflow_mobile/providers/profile_provider.dart';
import 'package:picflow_mobile/screens/photo_detail/photo_detail_screen.dart';
import 'package:picflow_mobile/screens/profile/profile_screen.dart';
import 'package:picflow_mobile/screens/upload/upload_photo_screen.dart';
import 'package:picflow_mobile/services/api_exception.dart';
import 'package:picflow_mobile/services/api_service.dart';
import 'package:picflow_mobile/services/photo_service.dart';
import 'package:picflow_mobile/services/realtime_service.dart';
import 'package:picflow_mobile/services/storage_service.dart';
import 'package:picflow_mobile/widgets/comment_section.dart';
import 'package:picflow_mobile/widgets/critique_section.dart';
import 'package:picflow_mobile/widgets/edit_photo_sheet.dart';
import 'package:picflow_mobile/widgets/edit_profile_sheet.dart';
import 'package:picflow_mobile/widgets/exif_metadata_panel.dart';
import 'package:picflow_mobile/widgets/notification_bell.dart';
import 'package:picflow_mobile/widgets/video_player_widget.dart';

void main() {
  testWidgets('PicFlow auth gate renders login screen when unauthenticated', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(
            (ref) => FakeAuthNotifier(
              const AuthState(status: AuthStatus.unauthenticated),
            ),
          ),
        ],
        child: const PicFlowApp(),
      ),
    );

    await tester.pumpAndSettle();

    // Verify presence of brand title and login elements
    expect(find.text('Pic'), findsOneWidget);
    expect(find.text('Flow'), findsOneWidget);
    expect(find.text('Welcome Back'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
  });

  testWidgets('NotificationBell opens activity screen with unread badge', (
    WidgetTester tester,
  ) async {
    final notification = AppNotification(
      id: 'n1',
      event: 'photo:liked',
      kind: NotificationKind.like,
      targetId: 'p1',
      actorName: 'lens',
      likesCount: 3,
      timestamp: DateTime(2026, 1, 1),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          notificationsProvider.overrideWith(
            (ref) => FakeNotificationsNotifier(items: [notification]),
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            appBar: AppBar(actions: [const NotificationBell()]),
          ),
        ),
      ),
    );

    await tester.pump();

    expect(find.text('1'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.notifications_none_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Aktivitas Langsung'), findsOneWidget);
    expect(find.text('Apresiasi baru'), findsOneWidget);

    await tester.tap(find.text('Tandai dibaca'));
    await tester.pumpAndSettle();

    expect(find.text('Tandai dibaca'), findsNothing);
  });

  testWidgets('EditProfileSheet validates username before saving', (
    WidgetTester tester,
  ) async {
    const user = UserModel(
      idUser: 'u1',
      username: 'lens',
      email: 'lens@picflow.studio',
      role: 'user',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(
            (ref) => FakeAuthNotifier(
              const AuthState(status: AuthStatus.authenticated, user: user),
            ),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(body: EditProfileSheet(user: user)),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Sunting Profil'), findsOneWidget);
    expect(find.byIcon(Icons.camera_alt_rounded), findsOneWidget);

    final usernameField = find.byWidgetPredicate(
      (widget) =>
          widget is TextField && widget.decoration?.labelText == 'Username',
    );
    await tester.enterText(usernameField, 'ab');
    await tester.tap(find.text('Simpan Perubahan'));
    await tester.pump();

    expect(find.text('Username harus 3–30 karakter.'), findsOneWidget);
  });

  testWidgets('ProfileScreen exposes category manager only to admins', (
    WidgetTester tester,
  ) async {
    Future<void> render(String role) async {
      await tester.pumpWidget(
        ProviderScope(
          key: ValueKey(role),
          overrides: [
            authProvider.overrideWith(
              (ref) => FakeAuthNotifier(
                AuthState(
                  status: AuthStatus.authenticated,
                  user: UserModel(
                    idUser: 'u1',
                    username: 'creator',
                    email: 'creator@picflow.studio',
                    role: role,
                  ),
                ),
              ),
            ),
            profileProvider.overrideWith(
              (ref) => FakeProfileNotifier(const ProfileState()),
            ),
          ],
          child: const MaterialApp(home: ProfileScreen()),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }

    await render('admin');
    expect(find.byIcon(Icons.admin_panel_settings_outlined), findsOneWidget);

    await render('user');
    expect(find.byIcon(Icons.admin_panel_settings_outlined), findsNothing);
  });

  testWidgets(
    'PicFlow renders MainNavigationShell with Feed when authenticated',
    (WidgetTester tester) async {
      const mockUser = UserModel(
        idUser: 'u1',
        username: 'testcreator',
        email: 'test@picflow.studio',
        role: 'user',
      );

      const mockPhoto = PhotoModel(
        idPhoto: 1,
        idUser: 'u1',
        title: 'Neon Tokyo',
        description: 'Night street photography',
        imageUrl: 'https://example.com/photo.jpg',
        thumbnailUrl: 'https://example.com/thumb.jpg',
        mediumUrl: 'https://example.com/med.jpg',
        highResUrl: 'https://example.com/high.jpg',
        cameraModel: 'SONY A7M4',
        aperture: 'f/1.8',
        likesCount: 12,
        commentsCount: 3,
        isLiked: false,
        creator: PhotoCreator(idUser: 'u1', username: 'testcreator'),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith(
              (ref) => FakeAuthNotifier(
                const AuthState(
                  status: AuthStatus.authenticated,
                  user: mockUser,
                ),
              ),
            ),
            categoriesProvider.overrideWith(
              (ref) async => [
                const CategoryModel(idCategory: 1, name: 'Street'),
                const CategoryModel(idCategory: 2, name: 'Portrait'),
              ],
            ),
            feedProvider.overrideWith(
              (ref) => FakeFeedNotifier(const FeedState(photos: [mockPhoto])),
            ),
            notificationsProvider.overrideWith(
              (ref) => FakeNotificationsNotifier(),
            ),
          ],
          child: const PicFlowApp(),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Verify presence of navigation items
      expect(find.text('Feed'), findsOneWidget);
      expect(find.text('Upload'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);

      // Verify feed item rendered
      expect(find.text('Neon Tokyo'), findsOneWidget);
      expect(find.text('Explore'), findsOneWidget);
      expect(find.text('Following'), findsOneWidget);
    },
  );

  testWidgets(
    'ExifMetadataPanel renders optical fields and handles N/A fallback',
    (WidgetTester tester) async {
      const fullPhoto = PhotoModel(
        idPhoto: 99,
        idUser: 'u1',
        title: 'Alpine Summit',
        imageUrl: 'https://example.com/alpine.jpg',
        thumbnailUrl: 'https://example.com/alpine.jpg',
        mediumUrl: 'https://example.com/alpine.jpg',
        highResUrl: 'https://example.com/alpine.jpg',
        cameraMake: 'Sony',
        cameraModel: 'ILCE-7M4',
        lens: 'FE 24-70mm F2.8 GM II',
        focalLength: '35mm',
        aperture: 'f/2.8',
        shutterSpeed: '1/1000s',
        iso: '100',
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: ExifMetadataPanel(photo: fullPhoto),
            ),
          ),
        ),
      );

      expect(find.text('Optical Specifications'), findsOneWidget);
      expect(find.text('Sony ILCE-7M4'), findsOneWidget);
      expect(find.text('FE 24-70mm F2.8 GM II'), findsOneWidget);
      expect(find.text('f/2.8'), findsOneWidget);
      expect(find.text('1/1000s'), findsOneWidget);
      expect(find.text('ISO 100'), findsOneWidget);
      expect(find.text('35mm'), findsOneWidget);
    },
  );

  testWidgets('PhotoDetailScreen renders photo info and action buttons', (
    WidgetTester tester,
  ) async {
    const testPhoto = PhotoModel(
      idPhoto: 42,
      idUser: 'u9',
      title: 'Candid Street',
      description: 'Captured in morning light with Leica M11.',
      imageUrl: 'https://example.com/candid.jpg',
      thumbnailUrl: 'https://example.com/candid.jpg',
      mediumUrl: 'https://example.com/candid.jpg',
      highResUrl: 'https://example.com/candid.jpg',
      cameraModel: 'Leica M11',
      aperture: 'f/1.4',
      shutterSpeed: '1/250s',
      likesCount: 8,
      commentsCount: 2,
      isLiked: true,
      creator: PhotoCreator(idUser: 'u9', username: 'leicacreator'),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          commentsProvider(42).overrideWith(
            (ref) => FakeCommentsNotifier(ref: ref),
          ),
          critiquesProvider(42).overrideWith(
            (ref) => FakeCritiquesNotifier(),
          ),
        ],
        child: MaterialApp(
          home: PhotoDetailScreen(photoId: 42, initialPhoto: testPhoto),
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Candid Street'), findsAtLeastNWidgets(1));
    expect(
      find.text('Captured in morning light with Leica M11.'),
      findsOneWidget,
    );
    expect(find.text('leicacreator'), findsOneWidget);
    expect(find.text('8'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('Pinch to zoom (up to 4x)'), findsOneWidget);
  });

  testWidgets('PhotoDetailScreen shows an inline player for video posts', (
    WidgetTester tester,
  ) async {
    const videoPhoto = PhotoModel(
      idPhoto: 43,
      idUser: 'u10',
      title: 'City walk',
      imageUrl: 'https://example.com/poster.jpg',
      thumbnailUrl: 'https://example.com/poster.jpg',
      mediumUrl: 'https://example.com/poster.jpg',
      highResUrl: 'https://example.com/poster.jpg',
      mediaType: 'video',
      videoUrl: 'https://example.com/clip.mp4',
      duration: 12.5,
      creator: PhotoCreator(idUser: 'u10', username: 'creator'),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          commentsProvider(43).overrideWith(
            (ref) => FakeCommentsNotifier(ref: ref),
          ),
          critiquesProvider(43).overrideWith(
            (ref) => FakeCritiquesNotifier(),
          ),
        ],
        child: MaterialApp(
          home: PhotoDetailScreen(photoId: 43, initialPhoto: videoPhoto),
        ),
      ),
    );

    await tester.pump();
    expect(find.byType(VideoPlayerWidget), findsOneWidget);
    expect(find.text('City walk'), findsAtLeastNWidgets(1));
  });

  testWidgets('CritiqueSection lets admins delete critiques from other users', (
    WidgetTester tester,
  ) async {
    const critique = CritiqueModel(
      idCritique: 'cr1',
      idPhoto: '42',
      idUser: 'u9',
      ratingComposition: 4,
      ratingLighting: 4,
      ratingColor: 4,
      ratingConcept: 4,
      overallScore: 4,
      strengths: 'Great mood',
      improvements: 'Tighter crop',
      user: CritiqueUser(idUser: 'u9', username: 'reviewer'),
      isOwner: false,
    );

    Future<void> render(String role) async {
      await tester.pumpWidget(
        ProviderScope(
          key: ValueKey(role),
          overrides: [
            authProvider.overrideWith(
              (ref) => FakeAuthNotifier(
                AuthState(
                  status: AuthStatus.authenticated,
                  user: UserModel(
                    idUser: 'admin-1',
                    username: 'moderator',
                    email: 'moderator@picflow.studio',
                    role: role,
                  ),
                ),
              ),
            ),
            critiquesProvider(42).overrideWith(
              (ref) => _StaticCritiquesNotifier(items: [critique]),
            ),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(child: CritiqueSection(photoId: 42)),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    await render('admin');
    expect(
      find.byWidgetPredicate(
        (widget) => widget is Text && (widget.data?.contains('Great mood') ?? false),
      ),
      findsOneWidget,
    );
    expect(find.text('Hapus (Admin)'), findsOneWidget);

    await render('user');
    expect(find.text('Hapus (Admin)'), findsNothing);
    expect(find.text('Hapus'), findsNothing);
  });

  testWidgets('CommentSection exposes delete action to admins on others comments', (
    WidgetTester tester,
  ) async {
    const comment = CommentModel(
      idComment: 'c1',
      idPhoto: '42',
      idUser: 'u9',
      content: 'Nice composition',
      user: CommentUser(idUser: 'u9', username: 'other'),
      isOwner: false,
    );

    Future<void> render(String role) async {
      await tester.pumpWidget(
        ProviderScope(
          key: ValueKey(role),
          overrides: [
            authProvider.overrideWith(
              (ref) => FakeAuthNotifier(
                AuthState(
                  status: AuthStatus.authenticated,
                  user: UserModel(
                    idUser: 'admin-1',
                    username: 'moderator',
                    email: 'moderator@picflow.studio',
                    role: role,
                  ),
                ),
              ),
            ),
            commentsProvider(42).overrideWith(
              (ref) => _StaticCommentsNotifier(ref: ref, items: [comment]),
            ),
          ],
          child: const MaterialApp(
            home: Scaffold(body: CommentSection(photoId: 42)),
          ),
        ),
      );
      await tester.pump();
    }

    await render('admin');
    expect(find.text('Nice composition'), findsOneWidget);
    expect(find.byIcon(Icons.delete_outline_rounded), findsOneWidget);

    await render('user');
    expect(find.byIcon(Icons.delete_outline_rounded), findsNothing);
  });

  testWidgets('PhotoDetailScreen offers deletion only to admins on others photos', (
    WidgetTester tester,
  ) async {
    const testPhoto = PhotoModel(
      idPhoto: 42,
      idUser: 'someone-else',
      title: 'Community Photo',
      imageUrl: 'https://example.com/community.jpg',
      thumbnailUrl: 'https://example.com/community.jpg',
      mediumUrl: 'https://example.com/community.jpg',
      highResUrl: 'https://example.com/community.jpg',
      isOwner: false,
    );

    Future<void> render(String role) async {
      await tester.pumpWidget(
        ProviderScope(
          key: ValueKey(role),
          overrides: [
            authProvider.overrideWith(
              (ref) => FakeAuthNotifier(
                AuthState(
                  status: AuthStatus.authenticated,
                  user: UserModel(
                    idUser: 'admin-1',
                    username: 'moderator',
                    email: 'moderator@picflow.studio',
                    role: role,
                  ),
                ),
              ),
            ),
            commentsProvider(42).overrideWith(
              (ref) => FakeCommentsNotifier(ref: ref),
            ),
            critiquesProvider(42).overrideWith(
              (ref) => FakeCritiquesNotifier(),
            ),
          ],
          child: MaterialApp(
            home: PhotoDetailScreen(photoId: 42, initialPhoto: testPhoto),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }

    await render('admin');
    expect(find.byType(PopupMenuButton<String>), findsOneWidget);
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Hapus (Admin)'), findsOneWidget);
    expect(find.text('Edit Metadata'), findsNothing);

    await render('user');
    expect(find.byType(PopupMenuButton<String>), findsNothing);
  });

  testWidgets(
    'UploadPhotoScreen renders curation studio form and picker trigger',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            categoriesProvider.overrideWith(
              (ref) async => [
                const CategoryModel(idCategory: 1, name: 'Landscape'),
              ],
            ),
          ],
          child: const MaterialApp(home: UploadPhotoScreen()),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Studio Kurasi'), findsOneWidget);
      expect(find.text('Sentuh untuk Memilih Foto'), findsOneWidget);
      expect(find.text('Judul Karya *'), findsOneWidget);
      expect(find.text('Kategori Fotografi *'), findsOneWidget);
      expect(find.text('Publikasikan Karya'), findsOneWidget);
      expect(find.text('Ekstraksi Otomatis EXIF'), findsOneWidget);
    },
  );

  testWidgets(
    'UploadPhotoScreen shows camera and gallery modal when tapping picker container',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            categoriesProvider.overrideWith(
              (ref) async => [
                const CategoryModel(idCategory: 1, name: 'Landscape'),
              ],
            ),
          ],
          child: const MaterialApp(home: UploadPhotoScreen()),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.text('Sentuh untuk Memilih Foto'));
      await tester.pumpAndSettle();

      expect(find.text('Pilih Sumber Foto'), findsOneWidget);
      expect(find.text('Ambil Foto dari Kamera'), findsOneWidget);
      expect(find.text('Pilih dari Galeri'), findsOneWidget);
    },
  );

  testWidgets('UploadPhotoScreen validates empty title and missing image', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          categoriesProvider.overrideWith(
            (ref) async => [
              const CategoryModel(idCategory: 1, name: 'Landscape'),
            ],
          ),
        ],
        child: const MaterialApp(home: UploadPhotoScreen()),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Attempt to submit without filling title or picking image
    final submitButton = find.text('Publikasikan Karya');
    await tester.ensureVisible(submitButton);
    await tester.pumpAndSettle();
    await tester.tap(submitButton);
    await tester.pumpAndSettle();

    // Form validation for title should trigger
    expect(find.text('Judul foto wajib diisi'), findsOneWidget);
  });

  test('PhotoModel.fromJson parses integer ISO and UUID idPhoto safely', () {
    final payload = {
      'id_photo': '8195b0c5-ba9d-4ddd-89c3-a4c512b69c30',
      'id_user': '578f0b0d-9bda-4448-83ca-5883df8b5ebf',
      'title': 'UI di sore hari',
      'image_url': 'https://res.cloudinary.com/test.jpg',
      'iso': 50,
      'camera_make': 'TECNO',
      'camera_model': 'TECNO CN5',
    };

    final photo = PhotoModel.fromJson(payload);
    expect(photo.idPhoto, '8195b0c5-ba9d-4ddd-89c3-a4c512b69c30');
    expect(photo.iso, '50');
    expect(photo.cameraMake, 'TECNO');
  });

  test('PhotoModel.fromJson parses video fields and keeps legacy photos', () {
    final video = PhotoModel.fromJson({
      'id_photo': 1,
      'title': 'City walk',
      'image_url': 'https://res.cloudinary.com/poster.jpg',
      'media_type': 'video',
      'video_url': 'https://res.cloudinary.com/clip.mp4',
      'duration': '12.34',
    });
    expect(video.isVideo, isTrue);
    expect(video.videoUrl, 'https://res.cloudinary.com/clip.mp4');
    expect(video.duration, 12.34);

    final legacy = PhotoModel.fromJson({
      'id_photo': 2,
      'title': 'Portrait',
      'image_url': 'https://res.cloudinary.com/photo.jpg',
    });
    expect(legacy.mediaType, 'image');
    expect(legacy.isVideo, isFalse);
    expect(legacy.videoUrl, isNull);
  });

  test(
    'NetworkConnectionException provides clear adb reverse diagnostic advice',
    () {
      final ex = NetworkConnectionException('Connection refused');
      expect(ex.message, contains('adb reverse tcp:8000 tcp:8000'));
      expect(ex.statusCode, 0);
    },
  );

  testWidgets(
    'ProfileScreen renders creator info, aggregate counters, and portfolio grid',
    (WidgetTester tester) async {
      const mockUser = UserModel(
        idUser: 'creator-99',
        username: 'lensmaster',
        email: 'lens@picflow.studio',
        role: 'user',
        bio: 'Landscape and street enthusiast.',
      );

      const mockPhoto = PhotoModel(
        idPhoto: 'p1',
        idUser: 'creator-99',
        title: 'Morning Misty Mountain',
        categoryName: 'Landscape',
        imageUrl: 'https://example.com/mist.jpg',
        thumbnailUrl: 'https://example.com/mist.jpg',
        mediumUrl: 'https://example.com/mist.jpg',
        highResUrl: 'https://example.com/mist.jpg',
        likesCount: 15,
        isOwner: true,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith(
              (ref) => FakeAuthNotifier(
                const AuthState(
                  status: AuthStatus.authenticated,
                  user: mockUser,
                ),
              ),
            ),
            profileProvider.overrideWith(
              (ref) => FakeProfileNotifier(
                const ProfileState(userPhotos: [mockPhoto]),
              ),
            ),
          ],
          child: const MaterialApp(home: ProfileScreen()),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Profil & Portofolio'), findsOneWidget);
      expect(find.text('lensmaster'), findsOneWidget);
      expect(find.text('PHOTOGRAPHER'), findsOneWidget);
      expect(find.text('Landscape and street enthusiast.'), findsOneWidget);
      expect(find.text('Karya Portofolio'), findsOneWidget);
      expect(find.text('1 Foto'), findsOneWidget);
      expect(find.text('Morning Misty Mountain'), findsOneWidget);
    },
  );

  testWidgets('ProfileScreen shows logout confirmation dialog', (
    WidgetTester tester,
  ) async {
    const mockUser = UserModel(
      idUser: 'creator-99',
      username: 'lensmaster',
      email: 'lens@picflow.studio',
      role: 'user',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(
            (ref) => FakeAuthNotifier(
              const AuthState(status: AuthStatus.authenticated, user: mockUser),
            ),
          ),
          profileProvider.overrideWith(
            (ref) => FakeProfileNotifier(const ProfileState()),
          ),
        ],
        child: const MaterialApp(home: ProfileScreen()),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Tap logout icon in AppBar
    await tester.tap(find.byIcon(Icons.logout_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Konfirmasi Keluar'), findsOneWidget);
    expect(find.text('Batal'), findsOneWidget);
    expect(find.text('Keluar'), findsOneWidget);
  });

  testWidgets(
    'EditPhotoSheet renders metadata edit form with title, category, and story',
    (WidgetTester tester) async {
      const mockPhoto = PhotoModel(
        idPhoto: 'p1',
        idUser: 'u1',
        title: 'Original Title',
        description: 'Original Story',
        idCategory: 1,
        categoryName: 'Landscape',
        imageUrl: 'https://example.com/p1.jpg',
        thumbnailUrl: 'https://example.com/p1.jpg',
        mediumUrl: 'https://example.com/p1.jpg',
        highResUrl: 'https://example.com/p1.jpg',
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            categoriesProvider.overrideWith(
              (ref) async => [
                const CategoryModel(idCategory: 1, name: 'Landscape'),
                const CategoryModel(idCategory: 2, name: 'Street'),
              ],
            ),
            profileProvider.overrideWith(
              (ref) => FakeProfileNotifier(const ProfileState()),
            ),
          ],
          child: const MaterialApp(
            home: Scaffold(body: EditPhotoSheet(photo: mockPhoto)),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Edit Metadata Karya'), findsOneWidget);
      expect(find.text('Judul Karya *'), findsOneWidget);
      expect(find.text('Original Title'), findsOneWidget);
      expect(find.text('Kategori Fotografi *'), findsOneWidget);
      expect(find.text('Deskripsi & Cerita'), findsOneWidget);
      expect(find.text('Original Story'), findsOneWidget);
      expect(find.text('Simpan Perubahan'), findsOneWidget);
    },
  );
}

class FakeProfileNotifier extends StateNotifier<ProfileState>
    implements ProfileNotifier {
  FakeProfileNotifier(super.state);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<void> fetchUserPhotos() async {}

  @override
  Future<bool> updatePhoto({
    required dynamic photoId,
    required String title,
    required int categoryId,
    String? description,
  }) async => true;

  @override
  Future<bool> deletePhoto(dynamic photoId) async => true;

  @override
  void clearMessages() {}
}

class FakeAuthNotifier extends StateNotifier<AuthState>
    implements AuthNotifier {
  FakeAuthNotifier(super.state);

  @override
  Future<void> checkAuthStatus() async {}

  @override
  Future<void> login({required String email, required String password}) async {}

  @override
  Future<void> register({
    required String username,
    required String email,
    required String password,
  }) async {}

  @override
  Future<void> logout() async {}

  @override
  Future<bool> updateProfile({
    String? fullName,
    String? bio,
    String? username,
  }) async => true;

  @override
  Future<bool> updateAvatar(XFile file) async => true;
}

class FakeFeedNotifier extends StateNotifier<FeedState>
    implements FeedNotifier {
  FakeFeedNotifier(super.state);

  @override
  Future<void> fetchFeed({bool isRefresh = false}) async {}

  @override
  void selectCategory(dynamic categoryId) {}

  @override
  void setFeedTab(String tab) {}

  @override
  Future<void> toggleLike(dynamic photoId) async {}

  @override
  void syncLike(
    dynamic photoId, {
    required bool isLiked,
    required int likesCount,
  }) {}

  @override
  void syncCommentsCount(dynamic photoId, {required int count}) {}
}

class _EmptyCommentsPhotoService extends PhotoService {
  _EmptyCommentsPhotoService()
    : super(apiService: ApiService(storageService: StorageService()));

  @override
  Future<List<CommentModel>> getComments(dynamic photoId) async => const [];
}

class FakeCommentsNotifier extends CommentsNotifier {
  FakeCommentsNotifier({required super.ref})
    : super(photoService: _EmptyCommentsPhotoService(), photoId: 42);
}

class _StaticCommentsNotifier extends CommentsNotifier {
  _StaticCommentsNotifier({required super.ref, required this.items})
    : super(photoService: _EmptyCommentsPhotoService(), photoId: 42) {
    state = CommentsState(comments: items);
  }

  final List<CommentModel> items;

  @override
  Future<void> fetchComments() async {}
}

class _EmptyCritiquesPhotoService extends PhotoService {
  _EmptyCritiquesPhotoService()
    : super(apiService: ApiService(storageService: StorageService()));

  @override
  Future<Map<String, dynamic>> getCritiques(dynamic photoId) async => {
    'critiques': const <CritiqueModel>[],
    'stats': const CritiqueStats(),
  };
}

class FakeCritiquesNotifier extends CritiquesNotifier {
  FakeCritiquesNotifier()
    : super(photoService: _EmptyCritiquesPhotoService(), photoId: 42);
}

class _StaticCritiquesNotifier extends CritiquesNotifier {
  _StaticCritiquesNotifier({required this.items})
    : super(photoService: _EmptyCritiquesPhotoService(), photoId: 42) {
    state = CritiquesState(critiques: items);
  }

  final List<CritiqueModel> items;

  @override
  Future<void> fetchCritiques() async {}
}

class _DummyRealtimeService extends RealtimeService {
  _DummyRealtimeService() : super(storageService: StorageService());
}

class FakeNotificationsNotifier extends NotificationsNotifier {
  FakeNotificationsNotifier({List<AppNotification> items = const []})
    : super(_DummyRealtimeService()) {
    if (items.isNotEmpty) {
      state = state.copyWith(
        items: items,
        status: NotificationsStatus.connected,
      );
    }
  }

  @override
  void connect() {}
}
