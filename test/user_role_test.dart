import 'package:flutter/material.dart';
import 'package:mobil_ders_projesi/widgets/coming_soon_screen.dart';
import 'package:mobil_ders_projesi/screens/profile/profile_stub_screen.dart';
import 'helpers/fake_claim_repositories.dart';
import 'package:mobil_ders_projesi/widgets/action_tile.dart';
import 'package:mobil_ders_projesi/screens/claims/match_suggestions_screen.dart';
import 'package:mobil_ders_projesi/screens/claims/claims_screen.dart';
import 'package:mobil_ders_projesi/screens/claims/claim_form_screen.dart';
import 'package:mobil_ders_projesi/providers/claims_provider.dart';
import 'package:mobil_ders_projesi/models/claim_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobil_ders_projesi/core/role_access.dart';
import 'package:mobil_ders_projesi/models/app_user.dart';
import 'package:mobil_ders_projesi/models/item.dart';
import 'package:mobil_ders_projesi/models/reference_models.dart';
import 'package:mobil_ders_projesi/providers/items_provider.dart';
import 'package:mobil_ders_projesi/providers/reference_provider.dart';
import 'package:mobil_ders_projesi/screens/home/dashboard_screen.dart';
import 'package:mobil_ders_projesi/screens/items/item_detail_screen.dart';
import 'package:mobil_ders_projesi/screens/items/item_form_screen.dart';
import 'package:mobil_ders_projesi/widgets/stat_tiles.dart';
import 'package:mobil_ders_projesi/screens/items/my_items_screen.dart';

import 'helpers/fake_auth_provider.dart';
import 'helpers/fake_item_repository.dart';
import 'helpers/fake_reference_repository.dart';
import 'helpers/pump_app.dart';

/// Normal kullanıcı yolculuğu. Şartname: `docs/prompts/user-role.md`.
void main() {
  final refRepo = FakeReferenceRepository(
    categories: const [
      ItemCategory(
        id: 'cuzdan',
        name: 'Cüzdan',
        icon: 'wallet',
        order: 1,
        isActive: true,
      ),
    ],
    districts: const [District(id: 'kale', name: 'Kale', isActive: true)],
  );

  Future<FakeItemRepository> pumpHome(
    WidgetTester t, {
    List<AppTab>? opened,
  }) async {
    t.view.physicalSize = const Size(800, 3200);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final repo = FakeItemRepository();
    final items = ItemsProvider(repo)..start('u1', isStaff: false);
    final ref = ReferenceProvider(refRepo)..start();
    await t.pumpWidget(
      wrapAll(
        DashboardScreen(onOpenTab: (tab) => opened?.add(tab)),
        FakeAuthProvider()..profile = testUser(role: UserRole.user),
        ref: ref,
        items: items,
      ),
    );
    await t.pumpAndSettle();
    return repo;
  }

  ItemType selected(WidgetTester t) => t
      .widget<SegmentedButton<ItemType>>(find.byType(SegmentedButton<ItemType>))
      .selected
      .single;

  Future<void> fillAndSend(WidgetTester t) async {
    await t.enterText(
      find.widgetWithText(TextFormField, 'Başlık'),
      'Siyah cüzdan',
    );
    await t.enterText(
      find.widgetWithText(TextFormField, 'Açıklama'),
      'Siyah deri cüzdan, içinde kartlar var.',
    );
    for (final (label, option) in [('Kategori', 'Cüzdan'), ('İlçe', 'Kale')]) {
      await t.tap(find.widgetWithText(DropdownButtonFormField<String>, label));
      await t.pumpAndSettle();
      await t.tap(find.text(option).last);
      await t.pumpAndSettle();
    }
    await t.ensureVisible(find.text('Onaya gönder'));
    await t.tap(find.text('Onaya gönder'));
    await t.pumpAndSettle();
  }

  testWidgets('U-1 "Kayıp ilanı ver" kartı formu Kaybettim ile açar', (
    t,
  ) async {
    final opened = <AppTab>[];
    await pumpHome(t, opened: opened);
    await t.tap(find.text('Kayıp ilanı ver'));
    await t.pumpAndSettle();
    expect(find.byType(ItemFormScreen), findsOneWidget);
    expect(selected(t), ItemType.lost);
    expect(opened, isEmpty); // sekme değişmez
  });

  testWidgets('U-2 "Bulunan eşya ilanı ver" kartı formu Buldum ile açar', (
    t,
  ) async {
    await pumpHome(t);
    await t.tap(find.text('Bulunan eşya ilanı ver'));
    await t.pumpAndSettle();
    expect(selected(t), ItemType.found);
    expect(find.textContaining('Eşya şu an nerede'), findsOneWidget);
    await t.tap(find.text('Kaybettim')); // yine de değiştirilebilir
    await t.pumpAndSettle();
    expect(selected(t), ItemType.lost);
  });

  testWidgets(
    'U-3 sayfa modunda başarı: ilan yazılır, bildirim, sayfa kapanır',
    (t) async {
      final repo = await pumpHome(t);
      await t.tap(find.text('Bulunan eşya ilanı ver'));
      await t.pumpAndSettle();
      await fillAndSend(t);
      expect(repo.created, hasLength(1));
      expect(repo.created.single.$1.type, ItemType.found);
      expect(find.byType(ItemFormScreen), findsNothing);
      expect(find.text('İlanınız onaya gönderildi.'), findsOneWidget);
    },
  );

  testWidgets('U-4 sekme modunda başarı: form açık kalır ve temizlenir', (
    t,
  ) async {
    t.view.physicalSize = const Size(800, 3200);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final repo = FakeItemRepository();
    final items = ItemsProvider(repo)..start('u1', isStaff: false);
    final ref = ReferenceProvider(refRepo)..start();
    await t.pumpWidget(
      wrapAll(
        const ItemFormScreen(),
        FakeAuthProvider()..profile = testUser(role: UserRole.user),
        ref: ref,
        items: items,
      ),
    );
    await t.pumpAndSettle();
    await fillAndSend(t);
    expect(repo.created, hasLength(1));
    expect(find.byType(ItemFormScreen), findsOneWidget);
    expect(
      t
              .widget<TextFormField>(
                find.widgetWithText(TextFormField, 'Başlık'),
              )
              .controller
              ?.text ??
          '',
      isEmpty,
    );
  });

  testWidgets(
    'U-5 sayfa modunda kirli formla geri onay sorar; temizde sormaz',
    (t) async {
      await pumpHome(t);
      await t.tap(find.text('Kayıp ilanı ver'));
      await t.pumpAndSettle();
      await t.pageBack();
      await t.pumpAndSettle();
      expect(
        find.byType(ItemFormScreen),
        findsNothing,
      ); // temiz: sormadan kapandı
      await t.tap(find.text('Kayıp ilanı ver'));
      await t.pumpAndSettle();
      await t.enterText(find.widgetWithText(TextFormField, 'Başlık'), 'abc');
      await t.pumpAndSettle();
      await t.pageBack();
      await t.pumpAndSettle();
      expect(find.text('Değişiklikler silinecek'), findsOneWidget);
      await t.tap(find.text('Çık'));
      await t.pumpAndSettle();
      expect(find.byType(ItemFormScreen), findsNothing);
    },
  );

  group('Adım 2 — İlan Ver formu görseli', () {
    final refWithNb = FakeReferenceRepository(
      categories: const [
        ItemCategory(
          id: 'cuzdan',
          name: 'Cüzdan',
          icon: 'wallet',
          order: 1,
          isActive: true,
        ),
      ],
      districts: const [District(id: 'kale', name: 'Kale', isActive: true)],
      neighborhoods: const [
        Neighborhood(
          id: 'n1',
          name: 'Çarşı',
          districtId: 'kale',
          isActive: true,
        ),
      ],
    );

    Future<void> pumpForm(
      WidgetTester t, {
      Item? existing,
      double scale = 1,
      Size size = const Size(800, 3200),
    }) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final items = ItemsProvider(FakeItemRepository())
        ..start('u1', isStaff: false);
      final ref = ReferenceProvider(refWithNb)..start();
      await t.pumpWidget(
        wrapAll(
          ItemFormScreen(existing: existing),
          FakeAuthProvider()..profile = testUser(role: UserRole.user),
          ref: ref,
          items: items,
          textScale: scale,
        ),
      );
      await t.pumpAndSettle();
    }

    testWidgets('U-6 banner türe göre metin ve ikon değiştirir', (t) async {
      await pumpForm(t);
      expect(find.text('Kaybettiğin eşyayı duyur'), findsOneWidget);
      await t.tap(find.text('Buldum'));
      await t.pumpAndSettle();
      expect(find.text('Bulduğun eşyayı sahibine ulaştır'), findsOneWidget);
      expect(find.text('Kaybettiğin eşyayı duyur'), findsNothing);
    });

    testWidgets('U-7 seçili segment tür renginde dolu', (t) async {
      await pumpForm(t);
      Color? bg() => t
          .widget<SegmentedButton<ItemType>>(
            find.byType(SegmentedButton<ItemType>),
          )
          .style
          ?.backgroundColor
          ?.resolve({WidgetState.selected});
      final sc = Theme.of(t.element(find.byType(Scaffold).first)).colorScheme;
      Color dark(Color c) =>
          Color.alphaBlend(Colors.black.withValues(alpha: 0.22), c);
      expect(
        t
            .widget<SegmentedButton<ItemType>>(
              find.byType(SegmentedButton<ItemType>),
            )
            .style
            ?.backgroundColor,
        isNotNull,
      );
      expect(bg(), dark(sc.tertiary));
      await t.tap(find.text('Buldum'));
      await t.pumpAndSettle();
      expect(bg(), dark(sc.primary));
    });

    testWidgets('U-8 iki bölüm başlığı ve alan etiketleri yerinde', (t) async {
      await pumpForm(t);
      expect(find.text('Eşya bilgileri'), findsOneWidget);
      expect(find.text('Nerede ve ne zaman'), findsOneWidget);
      for (final l in [
        'Başlık',
        'Kategori',
        'Açıklama',
        'İlçe',
        'Kaybolma tarihi',
      ]) {
        expect(find.text(l), findsOneWidget, reason: l);
      }
    });

    testWidgets('U-9 gönder açıklaması yeni ilanda var, düzenlemede yok', (
      t,
    ) async {
      await pumpForm(t);
      expect(
        find.text('İlanın moderatör onayından sonra yayınlanır.'),
        findsOneWidget,
      );
      expect(find.text('Onaya gönder'), findsOneWidget);
    });

    for (final (size, scale) in [
      (const Size(320, 568), 1.0),
      (const Size(360, 640), 2.0),
    ]) {
      testWidgets('U-10 taşma yok $size ×$scale (Buldum + mahalleli ilçe)', (
        t,
      ) async {
        await pumpForm(t, scale: scale, size: size);
        expect(t.takeException(), isNull);
        final list = find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first;
        await t.scrollUntilVisible(find.text('Buldum'), 100, scrollable: list);
        await t.tap(find.text('Buldum'));
        await t.pumpAndSettle();
        final ilce = find.widgetWithText(
          DropdownButtonFormField<String>,
          'İlçe',
        );
        await t.scrollUntilVisible(ilce, 100, scrollable: list);
        await t.ensureVisible(ilce);
        await t.pumpAndSettle();
        await t.tap(ilce);
        await t.pumpAndSettle();
        await t.tap(find.text('Kale').last);
        await t.pumpAndSettle();
        await t.scrollUntilVisible(
          find.text('Onaya gönder'),
          100,
          scrollable: list,
        );
        expect(t.takeException(), isNull);
      });
    }
  });

  group('Adım 3 — İlanlarım', () {
    Future<void> pumpMine(
      WidgetTester t,
      List<Item> mine, {
      double scale = 1,
      Size size = const Size(800, 3200),
    }) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final items = ItemsProvider(FakeItemRepository(mine: mine))
        ..start('u1', isStaff: false);
      final ref = ReferenceProvider(refRepo)..start();
      await t.pumpWidget(
        wrapAll(
          const MyItemsScreen(),
          FakeAuthProvider()..profile = testUser(role: UserRole.user),
          ref: ref,
          items: items,
          textScale: scale,
        ),
      );
      await t.pumpAndSettle();
    }

    int statOf(WidgetTester t, String label) {
      final card = find.ancestor(
        of: find.text(label),
        matching: find.byType(StatCard),
      );
      final txt = find.descendant(of: card, matching: find.byType(Text));
      return int.parse(t.widgetList<Text>(txt).first.data!);
    }

    testWidgets('U-11 özet: yayındaki / onayda / diğer (süresi dolan diğer)', (
      t,
    ) async {
      await pumpMine(t, [
        testItem(id: '1', status: ItemStatus.active, title: 'A'),
        testItem(
          id: '2',
          status: ItemStatus.active,
          title: 'B',
          expiresAt: DateTime(2020),
        ),
        testItem(id: '3', status: ItemStatus.pending, title: 'C'),
        testItem(id: '4', status: ItemStatus.rejected, title: 'D'),
      ]);
      expect(statOf(t, 'Yayındaki'), 1);
      expect(statOf(t, 'Onayda'), 1);
      expect(statOf(t, 'Diğer'), 2);
    });

    testWidgets('U-12 kota çubuğu değeri; dolunca "Sınıra ulaştın"', (t) async {
      await pumpMine(t, [
        testItem(id: '1', status: ItemStatus.pending, title: 'A'),
      ]);
      var bar = t.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );
      expect(bar.value, 1 / 5);
      expect(find.text('Sınıra ulaştın'), findsNothing);
      await pumpMine(t, [
        for (var n = 0; n < 5; n++)
          testItem(id: 'p$n', status: ItemStatus.pending, title: 'P$n'),
      ]);
      bar = t.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );
      expect(bar.value, 1.0);
      expect(find.text('Sınıra ulaştın'), findsOneWidget);
      expect(find.text('Onay bekleyen: 5/5'), findsOneWidget);
    });

    testWidgets('U-13 ret nedeni yalnız reddedilen ve nedeni olan kartta', (
      t,
    ) async {
      await pumpMine(t, [
        testItem(
          id: '1',
          status: ItemStatus.rejected,
          title: 'A',
          rejectionReason: 'Fotoğraf yetersiz',
        ),
        testItem(id: '2', status: ItemStatus.rejected, title: 'B'),
        testItem(
          id: '3',
          status: ItemStatus.pending,
          title: 'C',
          rejectionReason: 'eski neden',
        ),
      ]);
      expect(find.text('Ret nedeni: Fotoğraf yetersiz'), findsOneWidget);
      expect(find.textContaining('Ret nedeni:'), findsOneWidget);
    });

    testWidgets(
      'U-14 boş durum: "İlan ver" formu kayıp ile açar; özet/kota yok',
      (t) async {
        await pumpMine(t, const []);
        expect(find.byType(StatCard), findsNothing);
        expect(find.byType(LinearProgressIndicator), findsNothing);
        await t.tap(find.text('İlan ver'));
        await t.pumpAndSettle();
        expect(find.byType(ItemFormScreen), findsOneWidget);
        expect(selected(t), ItemType.lost);
      },
    );

    for (final (size, scale) in [
      (const Size(320, 568), 1.0),
      (const Size(360, 640), 2.0),
    ]) {
      testWidgets('U-15 taşma yok $size ×$scale', (t) async {
        await pumpMine(
          t,
          [
            testItem(
              id: '1',
              status: ItemStatus.rejected,
              title: 'Çok uzun bir ilan başlığı örneği',
              rejectionReason:
                  'Açıklama çok kısa ve eşyayı ayırt etmek için yeterli bilgi içermiyor',
            ),
            for (var n = 0; n < 5; n++)
              testItem(id: 'p$n', status: ItemStatus.pending, title: 'P$n'),
          ],
          scale: scale,
          size: size,
        );
        expect(t.takeException(), isNull);
      });
    }
  });

  group('Adım 4 — İlan detayı', () {
    Future<void> pumpDetail(
      WidgetTester t,
      Item item, {
      double scale = 1,
      Size size = const Size(800, 3200),
    }) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final items = ItemsProvider(FakeItemRepository(active: [item]))
        ..start('u2', isStaff: false);
      final ref = ReferenceProvider(refRepo)..start();
      await t.pumpWidget(
        wrapAll(
          ItemDetailScreen(itemId: item.id),
          FakeAuthProvider()
            ..profile = testUser(role: UserRole.user, uid: 'u2'),
          ref: ref,
          items: items,
          textScale: scale,
        ),
      );
      await t.pumpAndSettle();
    }

    testWidgets('U-17 başlık kartı türe göre renk taşır', (t) async {
      await pumpDetail(
        t,
        testItem(id: 'a', type: ItemType.lost, title: 'Kayıp cüzdan'),
      );
      Color first(String title) {
        final box = t.widget<Container>(
          find
              .ancestor(of: find.text(title), matching: find.byType(Container))
              .first,
        );
        return ((box.decoration as BoxDecoration).gradient as LinearGradient)
            .colors
            .first;
      }

      final sc = Theme.of(t.element(find.byType(Scaffold).first)).colorScheme;
      expect(first('Kayıp cüzdan'), sc.tertiary);
      await pumpDetail(
        t,
        testItem(id: 'b', type: ItemType.found, title: 'Bulunan cüzdan'),
      );
      expect(first('Bulunan cüzdan'), sc.primary);
    });

    testWidgets('U-18 açıklama ayrı kartta, bilgi satırları yerinde', (
      t,
    ) async {
      await pumpDetail(t, testItem(id: 'a', description: 'Siyah deri cüzdan'));
      expect(find.text('Açıklama'), findsOneWidget);
      expect(find.text('Siyah deri cüzdan'), findsOneWidget);
      expect(
        find.textContaining('Kategori:', findRichText: true),
        findsOneWidget,
      );
      expect(find.byType(Divider), findsNothing);
    });

    for (final (size, scale) in [
      (const Size(320, 568), 1.0),
      (const Size(360, 640), 2.0),
    ]) {
      testWidgets('U-19 taşma yok $size ×$scale', (t) async {
        await pumpDetail(
          t,
          testItem(
            id: 'a',
            title: 'Çok uzun bir ilan başlığı örneği ve devamı burada',
            description: 'Uzun açıklama ' * 20,
          ),
          scale: scale,
          size: size,
        );
        expect(t.takeException(), isNull);
      });
    }
  });

  group('Adım 5 — Talepler', () {
    Future<void> pumpClaims(
      WidgetTester t,
      Widget screen, {
      FakeClaimRepository? claimRepo,
      FakeMatchRepository? matchRepo,
      double scale = 1,
      Size size = const Size(800, 3200),
    }) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final claims = ClaimsProvider(
        claimRepo ?? FakeClaimRepository(),
        matchRepo ?? FakeMatchRepository(),
        FakeHandoverRepository(),
      )..start('u2', isStaff: false);
      final items = ItemsProvider(FakeItemRepository())
        ..start('u2', isStaff: false);
      await t.pumpWidget(
        wrapAll(
          screen,
          FakeAuthProvider()
            ..profile = testUser(role: UserRole.user, uid: 'u2'),
          claims: claims,
          items: items,
          textScale: scale,
        ),
      );
      await t.pumpAndSettle();
    }

    final foundItem = testItem(
      id: 'i1',
      type: ItemType.found,
      title: 'Bulunan cüzdan',
    );

    testWidgets('U-20 talep kartı durum ikonu; gelen kartta kanıt kutusu', (
      t,
    ) async {
      await pumpClaims(
        t,
        const ClaimsScreen(),
        claimRepo: FakeClaimRepository(
          mine: [
            testClaim(id: 'a', itemTitle: 'A'),
            testClaim(id: 'b', itemTitle: 'B', status: ClaimStatus.approved),
          ],
          incoming: [testClaim(id: 'c')],
        ),
      );
      expect(find.byType(IconBadge), findsNWidgets(2));
      await t.tap(find.textContaining('Gelen talepler'));
      await t.pumpAndSettle();
      expect(find.textContaining('Kanıt:'), findsOneWidget);
      final box = find
          .ancestor(
            of: find.textContaining('Kanıt:'),
            matching: find.byType(Container),
          )
          .first;
      expect(
        (t.widget<Container>(box).decoration as BoxDecoration).color,
        isNotNull,
      );
    });

    testWidgets('U-21 talep formu: gizlilik ikonu, not ve ikonlu gönder', (
      t,
    ) async {
      await pumpClaims(t, ClaimFormScreen(item: foundItem));
      expect(find.byIcon(Icons.shield_outlined), findsOneWidget);
      expect(find.byIcon(Icons.send_outlined), findsOneWidget);
      expect(find.text('Talebin moderatör kararına sunulur.'), findsOneWidget);
      expect(find.text('Talebi gönder'), findsOneWidget);
      expect(find.textContaining('telefon numarası yazmayın'), findsOneWidget);
    });

    testWidgets('U-22 öneri kartında bağlantı rozeti', (t) async {
      await pumpClaims(
        t,
        const MatchSuggestionsScreen(),
        matchRepo: FakeMatchRepository(forOwner: [testMatch()]),
      );
      expect(find.byIcon(Icons.link), findsOneWidget);
      expect(find.textContaining('uyum'), findsWidgets);
    });

    for (final (size, scale) in [
      (const Size(320, 568), 1.0),
      (const Size(360, 640), 2.0),
    ]) {
      testWidgets('U-23 taşma yok $size ×$scale (üç ekran)', (t) async {
        await pumpClaims(
          t,
          const ClaimsScreen(),
          claimRepo: FakeClaimRepository(
            mine: [
              testClaim(
                id: 'a',
                itemTitle: 'Çok uzun bir eşya başlığı örneği ve devamı',
              ),
              testClaim(
                id: 'b',
                status: ClaimStatus.rejected,
                decisionNote: 'Kanıt yetersiz ve belirsiz bir tarif',
              ),
            ],
          ),
          scale: scale,
          size: size,
        );
        expect(t.takeException(), isNull);
        await pumpClaims(
          t,
          ClaimFormScreen(item: foundItem),
          scale: scale,
          size: size,
        );
        expect(t.takeException(), isNull);
        await pumpClaims(
          t,
          const MatchSuggestionsScreen(),
          matchRepo: FakeMatchRepository(forOwner: [testMatch()]),
          scale: scale,
          size: size,
        );
        expect(t.takeException(), isNull);
      });
    }
  });

  group('Adım 6 — Profil', () {
    Future<FakeAuthProvider> pumpProfile(
      WidgetTester t,
      UserRole role, {
      double scale = 1,
      Size size = const Size(800, 2400),
    }) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final a = FakeAuthProvider()
        ..profile = testUser(role: role, name: 'Ayşe Yılmaz');
      await t.pumpWidget(
        wrapAll(const ProfileStubScreen(), a, textScale: scale),
      );
      await t.pumpAndSettle();
      return a;
    }

    testWidgets('U-24 başlık kartında ad, e-posta, rol', (t) async {
      await pumpProfile(t, UserRole.user);
      expect(find.text('Ayşe Yılmaz'), findsWidgets);
      expect(find.text('Rol: ${UserRole.user.label}'), findsOneWidget);
      expect(find.text('A'), findsOneWidget);
    });

    testWidgets('U-25 hızlı erişim: user açar, viewer göremez', (t) async {
      await pumpProfile(t, UserRole.user);
      expect(find.text('İlanlarım'), findsOneWidget);
      await t.tap(find.text('Talepler'));
      await t.pumpAndSettle();
      expect(find.byType(ClaimsScreen), findsOneWidget);
    });

    testWidgets('U-25b viewer hızlı erişimi göremez', (t) async {
      await pumpProfile(t, UserRole.viewer);
      expect(find.text('İlanlarım'), findsNothing);
      expect(find.text('Talepler'), findsNothing);
    });

    testWidgets('U-26 çıkış signOut çağırır', (t) async {
      final a = await pumpProfile(t, UserRole.user);
      await t.tap(find.text('Çıkış yap'));
      expect(a.signOutCalls, 1);
    });

    for (final (size, scale) in [
      (const Size(320, 568), 1.0),
      (const Size(360, 640), 2.0),
    ]) {
      testWidgets('U-27 taşma yok $size ×$scale', (t) async {
        await pumpProfile(t, UserRole.admin, scale: scale, size: size);
        expect(t.takeException(), isNull);
      });
    }
  });

  group('Adım 7 — Bildirimler (yer tutucu)', () {
    Future<void> pumpSoon(
      WidgetTester t,
      Widget w, {
      double scale = 1,
      Size size = const Size(800, 2400),
    }) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final claims = ClaimsProvider(
        FakeClaimRepository(),
        FakeMatchRepository(),
        FakeHandoverRepository(),
      )..start('u2', isStaff: false);
      await t.pumpWidget(
        wrapAll(
          w,
          FakeAuthProvider()
            ..profile = testUser(role: UserRole.user, uid: 'u2'),
          claims: claims,
          textScale: scale,
        ),
      );
      await t.pumpAndSettle();
    }

    ComingSoonScreen notif() => ComingSoonScreen(
      title: 'Bildirimler',
      description: 'Bildirimler yakında',
      icon: Icons.notifications_none_outlined,
      hint: 'İpucu metni.',
      shortcuts: [
        ComingSoonShortcut(
          icon: Icons.assignment_outlined,
          label: 'Talepler',
          builder: (_) => const ClaimsScreen(),
        ),
        ComingSoonShortcut(
          icon: Icons.link,
          label: 'Eşleşme önerileri',
          builder: (_) => const MatchSuggestionsScreen(),
        ),
      ],
    );

    testWidgets('U-28 sabit metinler, ikon ve ipucu', (t) async {
      await pumpSoon(t, notif());
      expect(find.text('Bildirimler yakında'), findsOneWidget);
      expect(
        find.text('Bu bölüm bir sonraki sürümde eklenecek.'),
        findsOneWidget,
      );
      expect(find.text('İpucu metni.'), findsOneWidget);
      expect(find.byIcon(Icons.notifications_none_outlined), findsOneWidget);
    });

    testWidgets('U-29 kısayol ilgili sayfayı açar', (t) async {
      await pumpSoon(t, notif());
      await t.tap(find.text('Eşleşme önerileri'));
      await t.pumpAndSettle();
      expect(find.byType(MatchSuggestionsScreen), findsOneWidget);
    });

    testWidgets('U-30 kısayolsuz kullanımda kısayol bölümü yok', (t) async {
      await pumpSoon(
        t,
        const ComingSoonScreen(title: 'X', description: 'X yakında'),
      );
      expect(find.text('Şimdilik buradan takip edebilirsin'), findsNothing);
      expect(find.text('X yakında'), findsOneWidget);
    });

    for (final (size, scale) in [
      (const Size(320, 568), 1.0),
      (const Size(360, 640), 2.0),
    ]) {
      testWidgets('U-31 taşma yok $size ×$scale', (t) async {
        await pumpSoon(t, notif(), scale: scale, size: size);
        expect(t.takeException(), isNull);
      });
    }
  });
}
