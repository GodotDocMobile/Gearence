# Gearence store assets

Generated store listing graphics for App Store and Google Play. All screenshots use real app captures from `screenshots/app_store_connect/` (iOS) and `screenshots/` (Android).

## Apple App Store

### Screenshots
- iPhone 6.9" (large display): `apple/iphone_6.9_en/` and `apple/iphone_6.9_zh/` — 1320 × 2868 PNG, RGB (no alpha).
- iPhone 6.3" (Dynamic Island medium display): `apple/iphone_6.3_en/` and `apple/iphone_6.3_zh/` — 1206 × 2622 PNG, RGB (no alpha). App Store Connect requires a screenshot for iPhone with Dynamic Island (medium display); this is the 6.3" size.
- iPad 13" (required because the app supports iPad): `apple/ipad_13_en/` and `apple/ipad_13_zh/` — 2064 × 2752 PNG, RGB (no alpha).
- Order 01–08 is the intended display order; the first three appear in search results where space allows.
- Source captures: iPhone 6.9", iPhone 6.3" and iPad 13" simulators in `screenshots/app_store_connect/`.

### Creative assets
- Product page header (21:9): `apple/header_en.png`, `apple/header_zh.png` — 3840 × 1646 PNG, RGB (no alpha). Key art stays inside the 1646 × 661 safe area (x 1097, y 493).
- Search results (3:2): `apple/search_results_en.png`, `apple/search_results_zh.png` — 3840 × 2560 PNG, RGB. Key art stays inside the 2168 × 1030 safe area (x 836, y 765).
- Universal header + search: `apple/universal_en.png`, `apple/universal_zh.png` — 5244 × 2950 PNG, RGB. Key art stays inside the 1402 × 962 safe area (x 1921, y 660). Use this as a single upload for both placements if preferred over separate assets.
- `apple/icon_1024.png` is a reference copy of the 1024 × 1024 app icon already in `ios/Runner/Assets.xcassets/AppIcon.appiconset/`. The App Store icon itself is delivered in the app binary.

### App Store notes
- No website URLs, pricing, Apple badges, awards, or third-party platform logos appear in the assets.
- English and Simplified Chinese copy is localized.
- 8 screenshots per device/language, all showing the app in use.

## Google Play

### Store listing copy
- English: `google_play/listing_en.md`
- Simplified Chinese: `google_play/listing_zh.md`
- Includes app name, short/full description, 0.6.2 What's new, store fields and graphics checklist.

### Store listing graphics
- App icon: `google_play/icon_512.png` — 512 × 512, 32-bit RGBA PNG, 22.7 KB (limit 1024 KB).
- Feature graphic: `google_play/feature_graphic_en.png`, `google_play/feature_graphic_zh.png` — 1024 × 500, 24-bit RGB PNG (no alpha).
  - No app-icon duplication, no device frames, no URLs, no banned promotional wording.
  - Brand text, headline, pills, and main UI card stay inside the central working safe zone (x 154–870, y 75–425).

### Phone screenshots
- `google_play/phone_screenshots_en/` and `google_play/phone_screenshots_zh/` — 1080 × 1920 PNG (9:16), RGB (no alpha), 8 per language.
- Android system status/navigation bars are cropped out.
- Each screenshot keeps the app UI as the dominant element; the tagline area is under 20% of the image.

### Suggested Play Console alt text
English:
1. `01_class_list.png` — "Gearence class list showing Godot 4.8 with 1,105 classes and an A–Z index"
2. `02_search.png` — "Search results for Node showing classes, properties, signals and enums in Gearence"
3. `03_class_detail.png` — "Class detail page with inheritance, description and member tabs"
4. `04_class_methods.png` — "Methods tab with signatures, arguments, return types and notes"
5. `05_filter.png` — "Class filter screen with node categories and a parent-class selector"
6. `06_drawer.png` — "Navigation drawer with theme, translation, text-size and monospace settings"
7. `07_text_size.png` — "Text size preview screen with live sample text"
8. `08_dark_mode.png` — "Gearence class reference in dark mode"

Simplified Chinese:
1. `01_class_list.png` — "Gearence 类列表，显示 Godot 4.8 的 1,105 个类与 A–Z 索引"
2. `02_search.png` — "搜索 Node 的结果，包含类、属性、信号和枚举"
3. `03_class_detail.png` — "类详情页，显示继承关系、说明与成员标签页"
4. `04_class_methods.png` — "方法标签页，显示签名、参数、返回值与说明"
5. `05_filter.png` — "类筛选界面，支持节点分类与父类选择"
6. `06_drawer.png` — "导航抽屉，包含主题、翻译、文字大小与等宽字体设置"
7. `07_text_size.png` — "文字大小预览界面，实时显示示例文本"
8. `08_dark_mode.png` — "Gearence 深色模式类参考界面"

### Not included yet
- Google Play 7"/10" tablet and Chromebook screenshots (optional; requires Android tablet captures in 9:16 or 16:9).
- App preview videos (iOS) / Play promo video (optional).
