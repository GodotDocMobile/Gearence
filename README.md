# Gearence

**Gearence** is a high-performance, third-party mobile documentation reader for the **Godot Engine**. Built for developers who need instant access to class references on the go, it provides a native, buttery-smooth experience even on resource-constrained hardware.

**[Download on Google Play](https://play.google.com/store/apps/details?id=com.fengjiongmax.godotclassreference)** | **[Download on AppStore](https://apps.apple.com/qa/app/godot-class-reference/id1523486419)** | **[Official Website](https://godotdocmobile.github.io/)**

---

## 📸 Screenshots

<p align="center">
  <img src="screenshots/01_class_list.png" width="200" alt="Class list" />
  <img src="screenshots/02_search.png" width="200" alt="Search" />
  <img src="screenshots/03_class_detail.png" width="200" alt="Class detail" />
  <img src="screenshots/04_class_methods.png" width="200" alt="Methods" />
</p>
<p align="center">
  <img src="screenshots/05_filter.png" width="200" alt="Class filter" />
  <img src="screenshots/06_drawer.png" width="200" alt="Drawer" />
  <img src="screenshots/07_text_size.png" width="200" alt="Text size preview" />
  <img src="screenshots/08_dark_mode.png" width="200" alt="Dark theme" />
</p>

---

## ✨ Features

* **Binary Speed**: Powered by **Isar Database**. Documentation is pre-compiled into binary format for near-instant loading and zero-latency tab switching.
* **Godot 2.0–4.8**: Browse documentation for 18 Godot versions, with offline switching between them.
* **Indexed Search**: Search classes, methods, properties, signals, constants, enums, theme properties, and annotations with instant match highlighting and category filters.
* **Class Filters**: Filter the class list by node category or by a single parent class, with an A–Z jump rail and persistent scrollbar for navigating 1,100+ classes.
* **Complete Class Reference**: Tabbed Info, Properties, Methods, Signals, Enums, Constants, Theme Properties, and Annotations views with BBCode formatting and cross-links between classes and members.
* **Translations**: Offline documentation translations with a readable language picker, including Simplified and Traditional Chinese, German, French, Spanish, Japanese, and more.
* **Reading Comfort**: Material 3 light and dark themes, adjustable text size with live preview, and an optional monospace font for API identifiers.
* **Offline First**: Full documentation is cached locally for reliable access without a network connection.
* **Low-Power Optimization**: Designed to stay smooth on entry-level hardware and media-consumption devices.

## 🛠️ Development

### Prerequisites

* **Flutter SDK**: Latest stable version.

### Installation

1. **Clone the repository:**
```bash
git clone https://github.com/GodotDocMobile/Gearence.git
cd Gearence
```

2. **Sync Data (Tools):**
Before running the app, you can use the sync tool to fetch the latest compiled binaries:
```bash
flutter pub get && flutter pub get -C tools/
dart run tools/fetch_isar.dart --output assets/
```

See [`tools/README.md`](tools/README.md) for details on fetching precompiled Isar files, building them from Godot source, and the publishing workflow.

3. **Run the app:**
```bash
flutter run
```

4. **Check the code:**
```bash
flutter analyze
flutter test
```

> The documentation tests validate the bundled Isar databases across all supported Godot versions and translations. Run `dart run tools/fetch_isar.dart --output assets/` first if `assets/` is empty; otherwise those tests are skipped.

---

## 🤝 Contributing

We love contributions! Since we've moved to a binary-dist model, please focus PRs on the **Flutter UI** or the **Dart Tooling**.

1. Fork the Project.
2. Create your Feature Branch (`git checkout -b feature/Optimization`).
3. Commit your Changes (`git commit -m 'Improve search latency'`).
4. Push to the Branch.
5. Open a Pull Request.

## ⚖️ License

Distributed under the **GNU General Public License v3.0**. See `LICENSE` for more information.

---

*Gearence is an independent project and is not affiliated with the official Godot Engine team.*
