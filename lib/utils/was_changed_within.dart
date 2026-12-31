import "dart:io";

/// Goes by the change time, since a copied file can keep the modification time
/// of the original.
///
/// Returns `false` if [file] doesn't exist.
bool wasChangedWithin(Duration duration, File file) =>
    file.statSync().changed.isAfter(DateTime.now().subtract(duration));
