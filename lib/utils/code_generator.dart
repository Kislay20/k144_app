// In lib/utils/code_generator.dart
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';

Future<String> generateUniqueInviteCode(FirebaseFirestore firestore) async {
  const chars = "ABCDEFGHIJKLMNPQRSTUVWXYZ123456789";
  final random = Random();
  String code;
  bool isUnique = false;
  int attempts = 0;

  do {
    String randomChars = String.fromCharCodes(Iterable.generate(
        6, (_) => chars.codeUnitAt(random.nextInt(chars.length))));
    code = '${randomChars.substring(0, 3)}-${randomChars.substring(3, 6)}';

    // This checks the correct 'inviteCodes' collection
    final inviteDoc = await firestore.collection("inviteCodes").doc(code).get();
    if (!inviteDoc.exists) {
      isUnique = true;
    }
    attempts++;
  } while (!isUnique && attempts < 10);

  if (!isUnique) {
    throw Exception("Failed to generate a unique invite code.");
  }
  return code;
}