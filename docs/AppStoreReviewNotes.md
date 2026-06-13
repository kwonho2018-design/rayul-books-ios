# App Store Review Notes (초안)

**App Name:** RAYUL BOOKS
**Subtitle:** 책을 읽읍시다
**Category:** Books
**Price:** Free (no IAP, no subscriptions, no ads)
**Support URL:** https://kwonho2018-design.github.io/book-content/support.html
**Privacy Policy URL:** https://kwonho2018-design.github.io/book-content/privacy-policy.html

## What this app does

RAYUL BOOKS is a native book curation app. The developer (content curator) publishes
book recommendations — metadata, original curator takeaways, and short reviews — and
users can browse, search, save books to a personal shelf, and keep private reading logs.

## Notes for the review team

1. **Content delivery (Guideline 2.5.2 compliance)**
   The app downloads only static data files — JSON, Markdown, and images — from a
   public GitHub Pages endpoint operated by the developer. It never downloads or
   executes code, JavaScript, dynamic frameworks, or plugins. Markdown is rendered
   with native SwiftUI text (no WebView).

2. **Not a repackaged website (Guideline 4.2)**
   All functionality is native: full-text search with Korean initial-consonant
   matching, category/tag/difficulty filters, curated collections, a personal
   library with reading statuses, reading timer and calendar, and a full offline
   cache. The app is fully usable offline with bundled sample content on first run.

3. **No user-generated content**
   Users cannot upload, post, or share anything. There is no admin or authoring
   screen in the app. All content is added by the developer through the GitHub
   repository only, validated by CI before deployment. Therefore no UGC
   moderation/reporting system is included.

4. **Privacy**
   No account, no login, no analytics, no ads, no tracking. All user data
   (saved books, notes, ratings, reading sessions) is stored locally on device
   with SwiftData and is never transmitted. Data collection: **None**.

5. **Notifications**
   The app does not request notification permission in version 1.0 and does not
   send local or remote notifications.

6. **External links / purchases**
   The app does not sell or unlock digital content, and does not direct users to
   external purchase mechanisms.

7. **Book rights / cover images**
   Book descriptions and reviews are original curator text. The app does not bundle
   third-party book cover images; when no licensed cover is provided, it renders a
   native placeholder cover.

## Demo / test instructions

- No login required. The app works immediately with bundled sample content.
- To test sync: launch with network on; the home screen shows the last-synced time.
- To test offline mode: enable Airplane Mode and relaunch — content remains
  available and the home screen shows an "offline content" indicator.

## Contact

kwonho2018@gmail.com
