import 'package:kite_ui/kite_ui.dart';

/// Maps a NAV approval status to the badge tone used across order screens.
KiteTone approvalStatusTone(String status) {
  return switch (status.trim().toLowerCase()) {
    'approved' => KiteTone.success,
    'open' || 'pending' => KiteTone.warning,
    'rejected' => KiteTone.danger,
    _ => KiteTone.neutral,
  };
}
