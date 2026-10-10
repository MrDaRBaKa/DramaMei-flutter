// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

/// Optional metadata capability alongside the existing EpisodeRepository.
/// Keeps checked-in generated entities stable until a planned codegen upgrade.
abstract class EpisodeTitleRepository {
  Future<String> titleFor(String episodeId);
}
