// Copyright (c) 2026 Mahmoud Fouda. First-party terms: LICENSE.md.

String taskDescription(Map<String, dynamic> task) => switch (task['kind']) {
      'daily_login' => 'Check in once per day. Resets at platform midnight.',
      'email_verified' => 'Verify your email address, then claim your Coins.',
      'favorites_threshold' =>
        'Add {count} published dramas to My List, then claim.',
      _ => 'Complete the task conditions, then claim your Coins.',
    };
