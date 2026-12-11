import 'package:flutter/widgets.dart';

import '../../domain/entities/employee.dart';

extension EmployeePhotoX on Employee {
  /// Profile picture for the avatar circle, or null to fall back to initials.
  ImageProvider? get photo {
    if (photoBytes != null) return MemoryImage(photoBytes!);
    if (photoUrl != null && photoUrl!.isNotEmpty) return NetworkImage(photoUrl!);
    return null;
  }
}
