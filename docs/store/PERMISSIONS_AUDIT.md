# Dealkr store permissions audit

30 November 2026. This inventory covers the checked-in Runner property lists and Android app manifests. Release archives and the Android manifest merger report are pending verification. Evidence paths are relative to the app named in each section.

## Customer iOS

| Usage string or capability | Status | Feature and source evidence |
| --- | --- | --- |
| `NSCameraUsageDescription` | Kept, revised | Capture sale, repair and return evidence. `lib/features/sell_phone/presentation/sell_new_screen.dart:279`, `lib/features/repair/presentation/screens/repair_request_screen.dart:767`, `lib/features/refund_requests/presentation/screens/return_request_screen.dart:122`. |
| `NSPhotoLibraryUsageDescription` | Kept, revised | Select photos and videos for sales, repairs and returns. `lib/features/sell_phone/presentation/sell_new_screen.dart:286`, `lib/features/repair/presentation/screens/repair_request_screen.dart:781`, `lib/features/refund_requests/presentation/screens/return_request_screen.dart:130`. |
| `NSMicrophoneUsageDescription` | Kept, revised | Voice search and audio in captured sale and return videos. `lib/features/search/presentation/screens/search_screen.dart:315`, `lib/features/sell_phone/presentation/sell_new_screen.dart:1501`, `lib/features/refund_requests/presentation/screens/return_request_screen.dart:140`. |
| `NSSpeechRecognitionUsageDescription` | Kept | Transcribe voice search. `lib/features/search/presentation/screens/search_screen.dart:344`. |
| `NSLocationWhenInUseUsageDescription` | Kept, revised | Find nearby storefronts and fill delivery addresses. `lib/features/location/data/guest_storefront_service.dart:25`, `lib/features/addresses/presentation/screens/add_edit_address_screen.dart:414`. |
| `NSLocationAlwaysAndWhenInUseUsageDescription` | Removed | Location is requested in the foreground. The geolocator Always authorization path is disabled in `ios/Podfile:44`. |
| `NSFaceIDUsageDescription` | Kept, revised | Wallet access and transfer confirmation. `lib/features/wallet/presentation/screens/wallet_screen.dart:110`, `lib/features/wallet/presentation/screens/send_money_screen.dart:88`. |
| `NSPhotoLibraryAddUsageDescription` | Removed | The app uploads captures and selections. The picker calls return files for upload without writing them back to the Photos library. `lib/features/sell_phone/presentation/sell_new_screen.dart:309`, `lib/features/refund_requests/presentation/screens/return_request_screen.dart:140`. |
| Remote notifications background mode | Kept | Firebase Messaging delivery in the background. `ios/Runner/Info.plist:68`, `lib/main.dart:74`, `lib/core/notifications/fcm_service.dart:167`. |

The active strings are in `ios/Runner/Info.plist:33`. The app has no contact picking or address-book access. The existing Runner privacy manifest declares app-local UserDefaults access in `ios/Runner/PrivacyInfo.xcprivacy:12`.

## Customer Android

| Manifest entry | Status | Feature and source evidence |
| --- | --- | --- |
| `INTERNET` | Kept | API requests and realtime services. `lib/core/network/dio_client.dart:40`, `lib/core/socket/socket_service.dart:72`. |
| `POST_NOTIFICATIONS` | Kept | FCM and foreground notification presentation. `lib/core/notifications/fcm_service.dart:167`, `lib/core/notifications/local_notification_service.dart:112`. |
| `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION` | Kept | Storefront and delivery-address location, with approximate location permitted by Android. `lib/features/location/data/guest_storefront_service.dart:25`. |
| `USE_BIOMETRIC` | Kept | Wallet unlock and transfer confirmation. `lib/features/wallet/presentation/screens/wallet_screen.dart:110`, `lib/features/wallet/presentation/screens/send_money_screen.dart:88`. |
| `VIBRATE` | Kept | Notification vibration. `lib/core/notifications/local_notification_service.dart:128`. |
| `RECORD_AUDIO` | Kept | In-app voice search. The microphone hardware feature remains optional. `lib/features/search/presentation/screens/search_screen.dart:315`, `android/app/src/main/AndroidManifest.xml:17`. |
| `RECEIVE_BOOT_COMPLETED` | Existing merge removal retained | Notifications are server-pushed and shown on receipt. `lib/core/notifications/fcm_service.dart:177`, `android/app/src/main/AndroidManifest.xml:24`. |
| `NFC` | Existing merge removal retained | Hosted Razorpay checkout. `lib/features/payments/presentation/service/razorpay_gateway_native.dart:34`, `android/app/src/main/AndroidManifest.xml:31`. |
| `com.google.android.gms.permission.AD_ID`, `ACCESS_ADSERVICES_ATTRIBUTION`, `ACCESS_ADSERVICES_AD_ID` | Existing merge removals retained | The manifest disables advertising personalization signals. `android/app/src/main/AndroidManifest.xml:39`, `android/app/src/main/AndroidManifest.xml:63`. |
| `READ_EXTERNAL_STORAGE`, `WRITE_EXTERNAL_STORAGE`, `MANAGE_EXTERNAL_STORAGE`, `READ_MEDIA_IMAGES`, `READ_MEDIA_VIDEO` | Explicit merge removals added | The system picker grants access to selected files. `lib/features/support/presentation/widgets/chat_attachments.dart:17`, `lib/features/refund_requests/presentation/screens/return_request_screen.dart:130`, `android/app/src/main/AndroidManifest.xml:46`. |
| `READ_PHONE_STATE`, `SYSTEM_ALERT_WINDOW` | Explicit merge removals added | Phone entry and OTP use the auth API. Screens and dialogs render within the app. `lib/features/auth/data/datasources/auth_remote_datasource.dart:12`, `android/app/src/main/AndroidManifest.xml:51`. |

The active source declarations are in `android/app/src/main/AndroidManifest.xml:3`. Android image capture uses the system camera via ImagePicker. Connectivity monitoring relies on the connectivity plugin’s network-state access. `lib/core/network/network_monitor.dart:7`.

## Vendor iOS

| Usage string | Status | Feature and source evidence |
| --- | --- | --- |
| `NSCameraUsageDescription` | Kept, revised | Capture product and auction media, verification documents, and order or repair evidence. `lib/features/products/presentation/widgets/media_widgets.dart:33`, `lib/features/auctions/presentation/steps/media_step.dart:279`, `lib/features/business_profile/presentation/kyc_documents_section.dart:44`. |
| `NSPhotoLibraryUsageDescription` | Kept, revised | Select listing media, verification documents and order or repair evidence. `lib/features/products/presentation/widgets/media_widgets.dart:39`, `lib/features/business_profile/presentation/kyc_documents_section.dart:44`, `lib/features/repair_book/presentation/screens/repair_request_screen.dart:793`. |
| `NSMicrophoneUsageDescription` | Added | Record audio in product and auction videos. `lib/features/products/presentation/widgets/media_widgets.dart:91`, `lib/features/auctions/presentation/steps/media_step.dart:294`. |
| `NSLocationWhenInUseUsageDescription` | Kept, revised | Pin the shop and fill a repair address. `lib/features/business_profile/presentation/shop_location_section.dart:37`, `lib/features/repair_book/presentation/screens/repair_add_address_screen.dart:55`. The Podfile disables Always authorization at `ios/Podfile:42`. |

The strings are in `ios/Runner/Info.plist:5`. The vendor app has no speech recognition, contacts, biometric or Firebase Messaging integration in its dependency list (`pubspec.yaml:12`). The Runner privacy manifest covers vendor registration and business details (`lib/features/auth/data/auth_repository.dart:50`, `lib/features/business_profile/data/business_models.dart:84`), location coordinates (`lib/features/business_profile/presentation/shop_location_section.dart:105`), media, identity documents and chat uploads (`lib/features/business_profile/data/business_repository.dart:39`, `lib/shared/widgets/chat_attachment.dart:41`), and payment, purchase and settlement data (`lib/features/subscription/application/subscription_providers.dart:38`, `lib/features/payouts/data/payout_repository.dart:13`).

Runner declares UserDefaults (`CA92.1`) for app-local settings and the payment SDK, and file timestamps (`C617.1`) for app-container media files. The local settings call is in `lib/features/repair_book/presentation/widgets/repair_guide.dart:19`. Media picking and app-cache file use are in `lib/features/products/presentation/widgets/media_widgets.dart:62` and `lib/features/repair_book/shims/pdf_file.dart:8`. Razorpay ships a separate manifest with device identifiers, crash and other diagnostic data alongside its checkout disclosures. Its bundled manifest uses the literal `Email address` in one entry. The Runner manifest uses the Apple category identifier. Verify the bundled SDK resources and resolved plug-in declarations in the final archive.

## Vendor Android

| Manifest entry | Status | Feature and source evidence |
| --- | --- | --- |
| `INTERNET` | Kept | API and checkout connectivity. `lib/core/network/dio_provider.dart:37`, `lib/features/subscription/application/subscription_providers.dart:43`. |
| `ACCESS_NETWORK_STATE` | Kept | Existing network-state access for the native checkout SDK. `pubspec.yaml:26`, `lib/features/subscription/application/subscription_providers.dart:38`. Confirm the SDK contribution in the release merger report. |
| `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION` | Kept | Foreground shop positioning and repair-address fill. `lib/features/business_profile/presentation/shop_location_section.dart:37`, `lib/features/repair_book/presentation/screens/repair_add_address_screen.dart:55`. |
| `READ_EXTERNAL_STORAGE`, `WRITE_EXTERNAL_STORAGE`, `MANAGE_EXTERNAL_STORAGE`, `READ_MEDIA_IMAGES`, `READ_MEDIA_VIDEO` | Explicit merge removals added | The system picker grants access to selected media and documents. `lib/features/products/presentation/widgets/media_widgets.dart:39`, `lib/shared/widgets/chat_attachment.dart:41`, `android/app/src/main/AndroidManifest.xml:10`. |
| `READ_PHONE_STATE`, `SYSTEM_ALERT_WINDOW` | Explicit merge removals added | OTP uses the auth API. Screens and dialogs render within the app. `lib/features/auth/data/auth_repository.dart:50`, `android/app/src/main/AndroidManifest.xml:15`. |
| `NFC` | Explicit merge removal added | Checkout and external UPI are the payment paths. `lib/features/subscription/application/subscription_providers.dart:43`, `android/app/src/main/AndroidManifest.xml:18`. |

The active source declarations are in `android/app/src/main/AndroidManifest.xml:3`. Android camera and video capture are delegated to the system camera through ImagePicker, which also handles choosing media. `lib/features/products/presentation/widgets/media_widgets.dart:87`.
