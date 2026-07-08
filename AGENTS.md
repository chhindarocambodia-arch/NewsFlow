## Goal — All Features Working
Production-ready Flutter news app with NewsAPI, Firebase auth, offline support, polished UI, and push notifications.

## Stack
- Flutter + Riverpod (state) + GoRouter (nav) + Material 3
- Firebase Auth (Google, Email, Guest) + Firestore + FCM
- NewsAPI (key: `73d972d0317c46bb823f285bb1c969e8`)
- Hive local cache (offline, bookmarks, history, settings)

## Features — All Working

### Auth
- Email/Password sign in & sign up
- Google Sign-In (web working; Android needs SHA-1 verification)
- Guest browsing
- Password reset (Firebase Admin API → service account JWT → `returnOobLink` → browser)
- Edit profile name
- Sign out

### News
- Explore with category chips (reordered by user interests, auto-selects first interest)
- Search articles
- Article detail view
- Bookmark / unbookmark (Firestore doc IDs base64Url-encoded to avoid `/`)
- Reading history
- Save to Hive (offline cache)

### Personalization
- Dark mode toggle (Profile screen)
- Interests selector dialog (pre-populates from Firestore)
- Categories reordered based on interests

### Notifications
- Push notifications toggle (wired to FCM deleteToken/getToken, instant UI via local state)
- FCM tokens saved to Firestore on sign-in, removed on sign-out
- Push server (Node.js/Express) broadcasts via Firebase Admin SDK
- "Send Test Notification" button in Settings
- Notification history screen
- Local notifications via flutter_local_notifications

### Data
- Clear cache
- Offline-first with Hive fallback

## Deployment
- **Web**: working (CORS proxy or direct API key)
- **Android**: build configured, SHA-1 (`83:8D:73:9D:6E:A6:47:A7:B2:70:FD:46:F8:B5:CC:17:F8:0D:85:9D`) in Firebase Console
- **iOS**: `GoogleService-Info.plist` not yet downloaded
- **Firebase**: Spark plan (no Cloud Functions)

## Key Files
| File | Purpose |
|---|---|
| `lib/core/services/notification_service.dart` | FCM init, token management, local notifications |
| `lib/presentation/settings/settings_screen.dart` | Push toggle + clear cache + test push button |
| `lib/presentation/profile/profile_screen.dart` | Dark mode, interests, edit profile, sign out |
| `lib/presentation/category/category_screen.dart` | Explore with interest-based reordering, ValueKey on NewsCard |
| `lib/presentation/search/search_screen.dart` | Search with ValueKey on NewsCard |
| `lib/presentation/article/article_detail_screen.dart` | Reactive bookmark icon via Consumer + provider select |
| `lib/data/services/remote/firebase_admin_service.dart` | Service account JWT for password reset |
| `lib/data/services/remote/firestore_service.dart` | `_docId()` encoding for bookmarks/history doc IDs |
| `lib/data/services/local/hive_service.dart` | Hive cache, debugPrint on all catches |
| `lib/data/models/bookmark_model.dart` | Uses shared parseTimestamp in fromJson/fromHive |
| `lib/data/models/user_model.dart` | Uses shared parseTimestamp, toJson/copyWith inside class |
| `lib/data/repositories/auth_repository_impl.dart` | Removed dead getCurrentUser/deleteAccount |
| `lib/domain/repositories/auth_repository.dart` | Removed dead deleteAccount/getCurrentUser |
| `lib/providers/auth/auth_provider.dart` | Auth state, sign in/out, password reset, FCM sync |
| `lib/providers/bookmark/bookmark_provider.dart` | Optimistic add/remove, _loadVersion guard, non-autoDispose, DI FirestoreService |
| `lib/providers/history/history_provider.dart` | Non-autoDispose, DI FirestoreService |
| `lib/providers/interests/interests_provider.dart` | DI FirestoreService, debugPrint on catch |
| `lib/core/utils/date_utils.dart` | Shared parseTimestamp / tryParseTimestamp — replaces 4 duplicate implementations |
| `server/index.js` | Push notification server (Express + Firebase Admin) |
| `server/start.bat` | Helper to extract service account from .env and start server |
| `.env` | `NEWS_API_KEY`, `FIREBASE_SERVICE_ACCOUNT_B64`, `PUSH_SERVER_URL` |
| `firestore.rules` | Deployed with `passwordResets` collection rule |

## Environment
- `.env` must be present (`NEWS_API_KEY`, `FIREBASE_SERVICE_ACCOUNT_B64`)
- `flutter clean` required after `.env` changes
- Service account private key (base64) in `.env` — dev-only; production should use a backend

## Remaining (non-blocking)
- Guest → real account data merge
- iOS Firebase config (`firebase_options.dart:40-48` placeholder values)
- Android build validation
- Cloud Functions (needs Blaze plan)

## Known Issues
- Guest users always used Hive (no ID restrictions) — their data was never affected
- Firestore doc ID fix (`_docId()`): any bookmarks/history saved before this fix are lost (Firestore silently rejected `/` in doc IDs)
- 3 analyzer infos: `use_null_aware_elements` in `news_api_service.dart` — harmless
- `flutter analyze` → 0 errors, 0 warnings, 3 infos
- `flutter build web --release` → succeeds
