/// One third-party component whose licence ships inside the app bundle.
///
/// App Review 5.2.1 asks for visible attribution of the work an app is built
/// on, and the MIT licence of this project requires the upstream copyright
/// notice to stay visible. Keeping the entries as data (rather than markup in
/// a view) keeps the list reviewable in one place.
class OpenSourceLicense {
  const OpenSourceLicense({
    required this.name,
    required this.licenseName,
    required this.repositoryUrl,
    required this.licenseUrl,
    this.copyright,
  });

  /// Human-readable component name, e.g. `llama.cpp`.
  final String name;

  /// Licence identifier shown to the user, e.g. `MIT`.
  final String licenseName;

  /// Copyright holder line, when the licence asks for attribution.
  final String? copyright;

  /// Where the component's source lives.
  final String repositoryUrl;

  /// Where the full licence text lives.
  final String licenseUrl;
}
