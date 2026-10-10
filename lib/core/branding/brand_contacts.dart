// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Provider-neutral seam for a future brand-settings API. No live endpoint.
class BrandContact {
  BrandContact({required this.label, required Uri address})
      : address = address {
    if (address.scheme != 'https' ||
        address.host.isEmpty ||
        address.userInfo.isNotEmpty) {
      throw ArgumentError(
          'Brand contact addresses require HTTPS without credentials.',);
    }
  }
  final String label;
  final Uri address;
}

final brandContactsProvider = Provider<List<BrandContact>>((ref) => const []);
