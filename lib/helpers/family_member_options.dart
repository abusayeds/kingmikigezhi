import 'package:event_sharing/controllers/auth_controller.dart';
import 'package:event_sharing/models/family_model.dart';
import 'package:event_sharing/services/api_service.dart';
import 'package:event_sharing/utils/relationship_label.dart';
import 'package:get/get.dart';

/// One choice in a "which family member" dropdown.
/// [userId] is empty for "Self" (the logged-in user).
typedef FamilyMemberOption = ({String label, String userId});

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
