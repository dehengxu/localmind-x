import 'models/open_source_license.dart';

/// The components this app redistributes, with the licence each one ships
/// under. Every entry is verified against the `LICENSE` file that actually
/// travels with the dependency (see `packages/` for the vendored ones).
///
/// This app itself is listed first: it is a fork of upstream LocalMind, and
/// the MIT licence of the upstream requires the original copyright notice to
/// be preserved (Apple 5.2.1 — attribution of the original work).
const List<OpenSourceLicense> openSourceLicenses = <OpenSourceLicense>[
  OpenSourceLicense(
    name: 'LocalMind',
    licenseName: 'MIT',
    copyright: 'Copyright (c) 2026 Abdul Momin Sakib',
    repositoryUrl: 'https://github.com/abdulmominsakib/localmind',
    licenseUrl:
        'https://github.com/abdulmominsakib/localmind/blob/main/LICENSE',
  ),
  OpenSourceLicense(
    name: 'llamadart',
    licenseName: 'MIT',
    copyright: 'Copyright (c) 2024 Jhin Lee',
    repositoryUrl: 'https://github.com/leehack/llamadart',
    licenseUrl: 'https://github.com/leehack/llamadart/blob/main/LICENSE',
  ),
  OpenSourceLicense(
    name: 'llama.cpp',
    licenseName: 'MIT',
    copyright: 'Copyright (c) 2023-2024 The ggml authors',
    repositoryUrl: 'https://github.com/ggml-org/llama.cpp',
    licenseUrl: 'https://github.com/ggml-org/llama.cpp/blob/master/LICENSE',
  ),
  OpenSourceLicense(
    name: 'flutter_gemma',
    licenseName: 'MIT',
    copyright: 'Copyright (c) 2024 Sasha Denisov',
    repositoryUrl: 'https://github.com/DenisovAV/flutter_gemma',
    licenseUrl:
        'https://github.com/DenisovAV/flutter_gemma/blob/main/packages/flutter_gemma_litertlm/LICENSE',
  ),
  OpenSourceLicense(
    name: 'audio_service',
    licenseName: 'MIT',
    copyright:
        'Copyright (c) 2018-2021 Ryan Heise and the project contributors',
    repositoryUrl: 'https://github.com/ryanheise/audio_service',
    licenseUrl:
        'https://github.com/ryanheise/audio_service/blob/master/LICENSE',
  ),
  OpenSourceLicense(
    name: 'clipboard',
    licenseName: 'BSD-3-Clause',
    copyright: 'Copyright 2020, the Clipboard project authors',
    repositoryUrl: 'https://github.com/samuelezedi/flutter_clipboard',
    licenseUrl:
        'https://github.com/samuelezedi/flutter_clipboard/blob/master/LICENSE',
  ),
  OpenSourceLicense(
    name: 'Flutter and Dart SDK',
    licenseName: 'BSD-3-Clause',
    copyright: 'Copyright 2018, The Flutter Authors',
    repositoryUrl: 'https://github.com/flutter/flutter',
    licenseUrl: 'https://github.com/flutter/flutter/blob/master/LICENSE',
  ),
];
