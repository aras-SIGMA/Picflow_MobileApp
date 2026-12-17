/// Client-side mirrors of the backend `updateProfile` validation rules.
class ProfileValidation {
  ProfileValidation._();

  static final RegExp usernamePattern = RegExp(r'^[a-zA-Z0-9_]+$');

  static String? validateFullName(String value) {
    if (value.trim().length > 100) {
      return 'Nama lengkap maksimal 100 karakter.';
    }
    return null;
  }

  static String? validateBio(String value) {
    if (value.trim().length > 500) {
      return 'Bio maksimal 500 karakter.';
    }
    return null;
  }

  static String? validateUsername(String value) {
    final trimmed = value.trim();
    if (trimmed.length < 3 || trimmed.length > 30) {
      return 'Username harus 3–30 karakter.';
    }
    if (!usernamePattern.hasMatch(trimmed)) {
      return 'Username hanya boleh huruf, angka, dan underscore.';
    }
    return null;
  }
}
