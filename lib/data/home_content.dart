import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

abstract interface class HomeContentSource {
  Future<HomeContent> load();
}

class FirestoreHomeContentSource implements HomeContentSource {
  FirestoreHomeContentSource({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  @override
  Future<HomeContent> load() async {
    final snapshots = await Future.wait([
      _firestore
          .collection('home_banners')
          .where('active', isEqualTo: true)
          .get(),
      _firestore.collection('home_tabs').where('active', isEqualTo: true).get(),
      _firestore
          .collection('home_categories')
          .where('active', isEqualTo: true)
          .get(),
      _firestore
          .collection('home_products')
          .where('active', isEqualTo: true)
          .get(),
    ]);

    final banners =
        snapshots[0].docs
            .map((document) => HomeBanner.fromMap(document.id, document.data()))
            .toList()
          ..sort((left, right) => left.order.compareTo(right.order));
    final tabs =
        snapshots[1].docs
            .map((document) => HomeTab.fromMap(document.id, document.data()))
            .toList()
          ..sort((left, right) => left.order.compareTo(right.order));
    final categories =
        snapshots[2].docs
            .map(
              (document) => HomeCategory.fromMap(document.id, document.data()),
            )
            .toList()
          ..sort((left, right) => left.order.compareTo(right.order));
    final products =
        snapshots[3].docs
            .map(
              (document) => HomeProduct.fromMap(document.id, document.data()),
            )
            .toList()
          ..sort((left, right) => left.order.compareTo(right.order));

    final user = _auth.currentUser;
    var userName = user?.displayName;
    if (user != null) {
      final profile = await _firestore.collection('users').doc(user.uid).get();
      final profileName = profile.data()?['displayName'];
      if (profileName is String && profileName.trim().isNotEmpty) {
        userName = profileName.trim();
      }
    }

    final trimmedUserName = userName?.trim();
    return HomeContent(
      userName: trimmedUserName == null || trimmedUserName.isEmpty
          ? 'there'
          : trimmedUserName,
      banners: banners,
      tabs: tabs,
      categories: categories,
      products: products,
    );
  }
}

class HomeContent {
  const HomeContent({
    required this.userName,
    required this.banners,
    required this.tabs,
    required this.categories,
    required this.products,
  });

  final String userName;
  final List<HomeBanner> banners;
  final List<HomeTab> tabs;
  final List<HomeCategory> categories;
  final List<HomeProduct> products;

  bool get isEmpty =>
      banners.isEmpty && tabs.isEmpty && categories.isEmpty && products.isEmpty;
}

class HomeBanner {
  const HomeBanner({
    required this.id,
    required this.imageAsset,
    required this.order,
  });

  factory HomeBanner.fromMap(String id, Map<String, dynamic> data) {
    return HomeBanner(
      id: id,
      imageAsset: _requiredString(id, data, 'imageAsset'),
      order: _requiredInt(id, data, 'order'),
    );
  }

  final String id;
  final String imageAsset;
  final int order;
}

class HomeTab {
  const HomeTab({
    required this.id,
    required this.label,
    required this.order,
    required this.selected,
  });

  factory HomeTab.fromMap(String id, Map<String, dynamic> data) {
    return HomeTab(
      id: id,
      label: _requiredString(id, data, 'label'),
      order: _requiredInt(id, data, 'order'),
      selected: data['selected'] == true,
    );
  }

  final String id;
  final String label;
  final int order;
  final bool selected;
}

class HomeCategory {
  const HomeCategory({
    required this.id,
    required this.name,
    required this.imageAsset,
    required this.order,
  });

  factory HomeCategory.fromMap(String id, Map<String, dynamic> data) {
    return HomeCategory(
      id: id,
      name: _requiredString(id, data, 'name'),
      imageAsset: _requiredString(id, data, 'imageAsset'),
      order: _requiredInt(id, data, 'order'),
    );
  }

  final String id;
  final String name;
  final String imageAsset;
  final int order;
}

class HomeProduct {
  const HomeProduct({
    required this.id,
    required this.name,
    required this.imageAsset,
    required this.price,
    required this.currencySymbol,
    required this.rating,
    required this.reviewCount,
    required this.order,
    this.categoryId,
    this.tabId,
    this.barcode,
  });

  factory HomeProduct.fromMap(String id, Map<String, dynamic> data) {
    return HomeProduct(
      id: id,
      name: _requiredString(id, data, 'name'),
      imageAsset: _requiredString(id, data, 'imageAsset'),
      price: _requiredNum(id, data, 'price').toDouble(),
      currencySymbol: _requiredString(id, data, 'currencySymbol'),
      rating: _requiredNum(id, data, 'rating').toDouble(),
      reviewCount: _requiredInt(id, data, 'reviewCount'),
      order: _requiredInt(id, data, 'order'),
      categoryId: data['categoryId'] as String?,
      tabId: data['tabId'] as String?,
      barcode: data['barcode'] as String?,
    );
  }

  final String id;
  final String name;
  final String imageAsset;
  final double price;
  final String currencySymbol;
  final double rating;
  final int reviewCount;
  final int order;
  final String? categoryId;
  final String? tabId;
  final String? barcode;
}

String _requiredString(String id, Map<String, dynamic> data, String field) {
  final value = data[field];
  if (value is String && value.trim().isNotEmpty) return value.trim();
  throw FormatException(
    'Firestore document "$id" requires a non-empty "$field" string.',
  );
}

num _requiredNum(String id, Map<String, dynamic> data, String field) {
  final value = data[field];
  if (value is num) return value;
  throw FormatException('Firestore document "$id" requires numeric "$field".');
}

int _requiredInt(String id, Map<String, dynamic> data, String field) {
  final value = _requiredNum(id, data, field);
  if (value % 1 == 0) return value.toInt();
  throw FormatException(
    'Firestore document "$id" requires an integer "$field".',
  );
}
