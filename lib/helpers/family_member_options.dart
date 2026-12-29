import 'package:event_sharing/controllers/auth_controller.dart';
import 'package:event_sharing/models/family_model.dart';
import 'package:event_sharing/services/api_service.dart';
import 'package:event_sharing/utils/relationship_label.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// One choice in a "which family member" dropdown.
/// [userId] is empty for "Self" (the logged-in user).
typedef FamilyMemberOption = ({String label, String userId});

/// One colour per person in the member dropdowns, by position: "Self" is
/// always first (green), then each family member in list order. The event
/// cards under the calendar use the selected person's colour as background.
const List<Color> familyMemberPalette = [
  Color(0xFF67AB9F), // Self: green
  Color(0xFFE8A87C), // peach
  Color(0xFF8FB8DE), // blue
  Color(0xFFC3A6D8), // lavender
  Color(0xFFE6C86E), // yellow
  Color(0xFFE59A9A), // rose
  Color(0xFF9CC98A), // leaf
  Color(0xFFB7A48B), // sand
];

Color familyMemberColor(int index) =>
    familyMemberPalette[index.abs() % familyMemberPalette.length];

/// Colour of the person with [userId] ('' = Self) within [options].
Color familyMemberColorFor(List<FamilyMemberOption> options, String userId) {
  final i = options.indexWhere((o) => o.userId == userId);
  return familyMemberColor(i < 0 ? 0 : i);
}

/// Small colour dot shown in front of a person's name.
Widget familyMemberDot(Color color, {double size = 10, Color? borderColor}) {
  return Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: color,
      shape: BoxShape.circle,
      border: borderColor == null
          ? null
          : Border.all(color: borderColor, width: 1),
    ),
  );
}

/// Logged-in user's id, or '' when unknown.
///
/// Falls back to the profile saved on the phone, so it is known right away
/// even while a slow network is still loading the profile.
String currentUserId() {
  try {
    final live = (Get.find<AuthController>().userProfile.value?['id'] ?? '')
        .toString()
        .trim();
    if (live.isNotEmpty) return live;
  } catch (_) {}
  try {
    return (Get.find<ApiService>().getSavedUserData()?['id'] ?? '')
        .toString()
        .trim();
  } catch (_) {
    return '';
  }
}

/// "Self" plus one entry per distinct family member, labelled
/// "Aria Chen (Spouse)". Used by the calendar filter and by the
/// Create (home) event form so both list the same people.
List<FamilyMemberOption> familyMemberOptions(List<FamilyMemberModel> members) {
  final options = <FamilyMemberOption>[(label: 'Self', userId: '')];
  final me = currentUserId();
  final seen = <String>{};

  for (final member in members) {
    final uid = member.userId.trim();
    // Skip the logged-in user (already "Self"; in another family they may be
    // listed as e.g. "Spouse") and anyone listed twice.
    if (uid.isEmpty ||
        uid == me ||
        (member.relationShip ?? '').trim() == 'Self') {
      continue;
    }
    if (!seen.add(uid)) continue;

    final name = [member.user?.firstName, member.user?.lastName]
        .whereType<String>()
        .where((e) => e.trim().isNotEmpty)
        .join(' ');
    final relation = relationshipLabel(member.relationShip);
    final String label;
    if (name.isNotEmpty) {
      label = relation == 'Member' ? name : '$name ($relation)';
    } else {
      label = relation;
    }
    options.add((label: label, userId: uid));
  }
  return options;
}
