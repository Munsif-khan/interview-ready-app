import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

/// Shrinks a picture and returns it as a "data:image/png;base64,..." text.
///
/// Used when Firebase Storage is not available (Storage needs a paid plan on new
/// projects). The text is saved in users/{uid}.photoUrl, which fits easily inside the
/// 1 MB Firestore document limit, so the profile picture works on the free Spark plan.
Future<String> makeInlineAvatar(Uint8List bytes) async {
  for (final size in const [256, 192, 128]) {
    final codec = await ui.instantiateImageCodec(bytes, targetWidth: size);
    final frame = await codec.getNextFrame();
    final data = await frame.image.toByteData(format: ui.ImageByteFormat.png);
    frame.image.dispose();
    codec.dispose();
    if (data == null) continue;
    final b64 = base64Encode(data.buffer.asUint8List());
    if (b64.length <= 450000) return 'data:image/png;base64,$b64';
  }
  throw Exception('This picture is too detailed. Please choose a smaller one.');
}
