# mxpertz

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Firebase setup

1. In Firebase Authentication, enable **Phone**, **Google**, and
   **Email/Password**.
2. The project's default Standard Firestore database has been created in
   `asia-south1` (Mumbai). Its security rules are deployed from
   `firestore.rules`.
3. The Firebase Android app for package `com.example.mxpertz` already has these
   debug signing fingerprints registered. They let Phone Auth and Google
   Sign-In verify this computer's debug build:

   - SHA-1: `59:E3:19:84:5E:7A:69:6C:95:86:47:FD:1E:D1:3B:55:7E:D3:6C:08`
   - SHA-256: `55:55:23:41:0D:8F:36:34:86:23:00:A6:58:3A:0B:F3:D8:7F:06:F8:4B:28:FE:73:77:00:1B:7F:28:B0:40:D5`

4. In **Authentication > Settings**, make sure the SMS region policy permits
   India (`+91`). Use a physical Android phone for a real SMS; emulator testing
   should use Firebase fictional phone numbers.
5. Firebase currently requires a linked Cloud Billing account (Blaze plan) to
   send verification SMS. Linking billing can incur charges. The Firebase
   Console screenshot for this project also shows a 10-SMS/day quota for new
   projects. This project is still on Spark and has no open billing account
   available to the connected Google account, so create/select a billing
   account from the Firebase Console's **Upgrade** flow to enable real SMS.
   For free development testing, configure a fictional test number and code in
   the Phone provider settings; Firebase will not send an SMS for that number.
   Billing does not guarantee delivery to every carrier.

   After enabling Google, download a fresh `google-services.json` and replace
   `android/app/google-services.json`. The current file has no web OAuth client,
   which Google Sign-In needs.
6. FlutterFire CLI has been run for the Android app and generated
   `lib/firebase_options.dart`, which `lib/main.dart` uses to initialize
   Firebase. To reconfigure it or redeploy the rules:

   ```powershell
   flutterfire configure --project <firebase-project-id> --platforms android
   firebase deploy --only firestore:rules --project <firebase-project-id>
   ```

7. The following active documents are seeded in Firestore. The `imageAsset`
   values refer to images bundled in this app; do not upload them to Storage.

### Home content collections

Every document below needs `active: true` and an integer `order`.

| Collection | Document ID | Other fields |
| --- | --- | --- |
| `home_banners` | `new-arrivals` | `imageAsset: "assets/images/home_banner.png"` |
| `home_tabs` | `recommend` | `label: "Recommend"`, `selected: true` |
| `home_tabs` | `cell-phone` | `label: "Cell Phone"`, `selected: false` |
| `home_tabs` | `car-products` | `label: "Car Products"`, `selected: false` |
| `home_tabs` | `department-store` | `label: "Department Store"`, `selected: false` |
| `home_categories` | `beauty` | `name: "Beauty"`, `imageAsset: "assets/images/category_beauty_icon.png"` |
| `home_categories` | `offers` | `name: "Offers"`, `imageAsset: "assets/images/category_offers_icon.png"` |
| `home_categories` | `fashion` | `name: "Fashion"`, `imageAsset: "assets/images/category_fashion_icon.png"` |
| `home_categories` | `home` | `name: "Home"`, `imageAsset: "assets/images/category_home_icon.png"` |
| `home_categories` | `shirt` | `name: "Shirt"`, `imageAsset: "assets/images/category_shirt_icon.png"` |
| `home_categories` | `woman-bag` | `name: "Woman Bag"`, `imageAsset: "assets/images/category_woman_bag_icon.png"` |
| `home_categories` | `dress` | `name: "Dress"`, `imageAsset: "assets/images/category_dress_icon.png"` |
| `home_categories` | `mobiles` | `name: "Mobiles"`, `imageAsset: "assets/images/category_mobiles_icon.png"` |
| `home_products` | `multi-kit` | `name: "Multi Kit"`, `imageAsset: "assets/images/product_multi_kit_image.png"`, `categoryId: "beauty"`, `price: 500`, `currencySymbol: "$"`, `rating: 4.6`, `reviewCount: 86` |
| `home_products` | `lipstick` | `name: "Lipstick"`, `imageAsset: "assets/images/product_lipstick_image.png"`, `categoryId: "beauty"`, `price: 400`, `currencySymbol: "$"`, `rating: 4.6`, `reviewCount: 86` |

Set each collection's `order` to the row's zero-based position (for example,
the banner and first tab use `0`, the second tab uses `1`). Sign-up creates a
private `users/{uid}` profile automatically after Firebase Authentication
creates the account. Passwords are never stored in Firestore.

## Store interactions

- The home cart writes to `users/{uid}/cart/{productId}` and stays synced through
  Firestore. Checkout writes an order to `users/{uid}/orders/{orderId}` and
  clears the cart.
- The Messages tab stores the signed-in user's outgoing messages in
  `users/{uid}/messages`. Replies require a support/admin client that writes to
  this collection; this Flutter app currently provides the customer message
  side.
- Category filtering uses each product's `categoryId`. The seeded products are
  currently assigned to `beauty`; add more product documents and category IDs
  in Firestore to populate the other categories.
- Home tabs filter products using an optional `tabId` field. If it is absent,
  the tab also checks `categoryId` (for example, use `mobiles` for Cell Phone,
  `car-products` for Car Products, and `home` for Department Store). Recommend
  shows all active products. Search checks product name, document ID, and
  optional `barcode` field. The scan button reads a barcode with the camera and
  adds the product to the cart when its `barcode` or document ID matches.
- Product favourites are stored per user in `users/{uid}/favorites/{productId}`
  and require the matching Firestore rule in `firestore.rules`.

## Facebook Login for Android

The app uses `flutter_facebook_auth` and Firebase's enabled `facebook.com`
provider. Firebase already has the Facebook App ID configured. The Meta Client
Token is needed by the Android Facebook SDK; add it to the ignored local file
`android/local.properties` before building:

```properties
facebook.app.id=1234186729179668
facebook.client.token=YOUR_META_CLIENT_TOKEN
```

In Meta for Developers, add Android package `com.example.mxpertz` and register
the release key hash for this APK:
`WeMZhF56aWyVhkf9HtE7VX7TbAg=`. The Firebase Facebook provider must retain the
same Meta App ID and App Secret, and Facebook Login must be enabled for the Meta
app. Meta may also require the app owner/testers to have an app role while the
Meta app is in Development mode.
