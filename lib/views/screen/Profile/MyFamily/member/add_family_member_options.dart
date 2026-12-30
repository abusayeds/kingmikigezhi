import 'package:event_sharing/controllers/family_controller.dart';
import 'package:event_sharing/helpers/app_feedback.dart';
import 'package:event_sharing/helpers/family_member_options.dart';
import 'package:event_sharing/helpers/route.dart';
import 'package:event_sharing/services/api_service.dart';
import 'package:event_sharing/utils/api_constants.dart';
import 'package:event_sharing/utils/app_colors.dart';
import 'package:event_sharing/utils/app_images.dart';
import 'package:event_sharing/utils/style.dart';
import 'package:event_sharing/views/base/app_remote_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

/// "Add member" in My Family: choose between adding existing connections
/// (#1) and creating a new member account (#2).
Future<void> showAddFamilyMemberOptions(
    BuildContext context, String? familyId) async {
  final choice = await showModalBottomSheet<String>(
    context: context,
    backgroundColor: AppColors.backgroundColor,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
    ),
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 16.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40.w,
              height: 4.h,
              decoration: BoxDecoration(
                color: AppColors.greyColor,
                borderRadius: BorderRadius.circular(2.r),
              ),
            ),
            SizedBox(height: 16.h),
            Text('Add Member',
                style: AppStyles.fontSize18(color: AppColors.borderColor)),
            SizedBox(height: 16.h),
            _optionTile(
              icon: Icons.person_search_outlined,
              title: 'Search Connections',
              subtitle: 'Add people you are already connected with',
              onTap: () => Navigator.pop(sheetContext, 'search'),
            ),
            SizedBox(height: 10.h),
            _optionTile(
              icon: Icons.person_add_alt_1_outlined,
              title: 'Create Member',
              subtitle: 'Create a new account for a family member',
              onTap: () => Navigator.pop(sheetContext, 'create'),
            ),
          ],
        ),
      ),
    ),
  );

  if (choice == 'create') {
    Get.toNamed(AppRoutes.createMemberProfileScreen,
        arguments: {'familyId': familyId});
  } else if (choice == 'search') {
    if (familyId == null || familyId.isEmpty) {
      AppFeedback.error('Please create a family first.');
      return;
    }
    if (!context.mounted) return;
    await showDialog(
      context: context,
      builder: (_) => _SearchConnectionsDialog(familyId: familyId),
    );
  }
}

Widget _optionTile({
  required IconData icon,
  required String title,
  required String subtitle,
  required VoidCallback onTap,
}) {
  return Material(
    color: AppColors.fillColor,
    borderRadius: BorderRadius.circular(12.r),
    child: InkWell(
      borderRadius: BorderRadius.circular(12.r),
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(color: AppColors.primaryColor, width: 1),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.primaryColor, size: 24.sp),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                          fontSize: 15.sp,
                          fontWeight: FontWeight.w600,
                          color: Colors.black)),
                  SizedBox(height: 2.h),
                  Text(subtitle,
                      style: TextStyle(
                          fontSize: 11.sp, color: AppColors.color8C8C8C)),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: AppColors.primaryColor),
          ],
        ),
      ),
    ),
  );
}

/// One connection in the picker.
class _Person {
  final String id;
  final String name;
  final String username;
  final String picture;
  const _Person(this.id, this.name, this.username, this.picture);
}

/// Popup listing the user's connections, with search and multiple selection.
class _SearchConnectionsDialog extends StatefulWidget {
  final String familyId;
  const _SearchConnectionsDialog({required this.familyId});

  @override
  State<_SearchConnectionsDialog> createState() =>
      _SearchConnectionsDialogState();
}

class _SearchConnectionsDialogState extends State<_SearchConnectionsDialog> {
  final ApiService _api = Get.find<ApiService>();
  final FamilyController _family = Get.find<FamilyController>();
  final TextEditingController _search = TextEditingController();

  List<_Person> _people = [];
  final Set<String> _selected = {};
  Set<String> _alreadyIn = {};
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _alreadyIn = {
      ..._family.familyMembers.map((m) => m.userId),
      ..._family.familyOwners.map((m) => m.userId),
    };
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final me = currentUserId();
      final response =
          await _api.get('${ApiConstants.getMyConnections}?page=1&limit=100');
      if (response is Map && response['success'] == true) {
        final List<dynamic> data = response['data'] ?? [];
        final seen = <String>{};
        final people = <_Person>[];
        for (final raw in data) {
          if (raw is! Map) continue;
          Map peer = raw;
          // my-connections rows carry both sides; keep the other person.
          if (raw['requester'] is Map || raw['receiver'] is Map) {
            final req = (raw['requester'] as Map?) ?? {};
            final rec = (raw['receiver'] as Map?) ?? {};
            peer = req['id']?.toString() == me ? rec : req;
          }
          final id = (peer['id'] ?? '').toString();
          if (id.isEmpty || id == me || !seen.add(id)) continue;
          final name =
              '${peer['firstName'] ?? ''} ${peer['lastName'] ?? ''}'.trim();
          people.add(_Person(
            id,
            name.isEmpty ? (peer['username'] ?? 'Unknown').toString() : name,
            (peer['username'] ?? '').toString(),
            (peer['profilePicture'] ?? '').toString(),
          ));
        }
        people.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        if (!mounted) return;
        setState(() {
          _people = people;
          _loading = false;
        });
      } else {
        if (!mounted) return;
        setState(() {
          _loading = false;
          _error = (response is Map ? response['message'] : null)?.toString() ??
              'Could not load connections.';
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load connections.';
      });
    }
  }

  List<_Person> get _visible {
    final q = _search.text.trim().toLowerCase();
    if (q.isEmpty) return _people;
    return _people
        .where((p) =>
            p.name.toLowerCase().contains(q) ||
            p.username.toLowerCase().contains(q))
        .toList();
  }

  Future<void> _add() async {
    if (_selected.isEmpty || _saving) return;
    setState(() => _saving = true);
    try {
      final response = await _api.post(
        ApiConstants.addConnectionsToFamily,
        body: {'familyId': widget.familyId, 'userIds': _selected.toList()},
      );
      if (response is Map && response['success'] == true) {
        AppFeedback.success(
            (response['message'] ?? 'Members added to the family.').toString());
        if (mounted) Navigator.pop(context);
        // Refresh the lists in the background; the popup is already closed.
        _family
            .fetchFamilyMembers(widget.familyId, showErrorToast: false)
            .then((_) => _family.fetchFamilyMembers(widget.familyId,
                isOwner: true, showErrorToast: false));
        return;
      }
      AppFeedback.error((response is Map ? response['message'] : null)
              ?.toString() ??
          'Could not add members. Please try again.');
    } catch (e) {
      AppFeedback.error('Could not add members. Please try again.');
    }
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visible;
    return Dialog(
      backgroundColor: AppColors.backgroundColor,
      insetPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 40.h),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.r)),
      child: Padding(
        padding: EdgeInsets.all(16.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('Search Connections',
                      style: TextStyle(
                          fontSize: 17.sp, fontWeight: FontWeight.w600)),
                ),
                InkWell(
                  onTap: () => Navigator.pop(context),
                  child: Icon(Icons.close, color: AppColors.primaryColor),
                ),
              ],
            ),
            SizedBox(height: 12.h),
            Container(
              height: AppStyles.standardHeight,
              padding: EdgeInsets.symmetric(horizontal: 12.w),
              decoration: BoxDecoration(
                color: AppColors.fillColor,
                borderRadius: BorderRadius.circular(8.r),
                border: Border.all(color: AppColors.primaryColor, width: 1),
              ),
              alignment: Alignment.center,
              child: TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                style: TextStyle(fontSize: 13.sp),
                decoration: InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  hintText: 'Search by name',
                  hintStyle: TextStyle(
                      color: AppColors.hintColor,
                      fontFamily: 'Poppins',
                      fontSize: 13.sp),
                  suffixIcon:
                      Icon(Icons.search, color: AppColors.primaryColor),
                  suffixIconConstraints:
                      BoxConstraints(minWidth: 32.w, minHeight: 24.h),
                ),
              ),
            ),
            SizedBox(height: 8.h),
            // Fixed height so the popup does not jump while searching.
            SizedBox(height: 360.h, child: _body(visible)),
            SizedBox(height: 12.h),
            SizedBox(
              height: 48.h,
              child: ElevatedButton(
                onPressed: _selected.isEmpty || _saving ? null : _add,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.buttonColor,
                  disabledBackgroundColor:
                      AppColors.buttonColor.withValues(alpha: 0.45),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8.r)),
                ),
                child: _saving
                    ? SizedBox(
                        width: 20.w,
                        height: 20.w,
                        child: const CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : Text(
                        _selected.isEmpty
                            ? 'Add'
                            : 'Add (${_selected.length})',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 15.sp,
                            fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body(List<_Person> visible) {
    if (_loading) {
      return Center(
          child: CircularProgressIndicator(color: AppColors.primaryColor));
    }
    if (_error != null) {
      return Center(
          child: Text(_error!,
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.greyColor, fontSize: 13.sp)));
    }
    if (visible.isEmpty) {
      return Center(
        child: Text(
          _people.isEmpty ? 'You have no connections yet.' : 'No match found.',
          style: TextStyle(color: AppColors.greyColor, fontSize: 13.sp),
        ),
      );
    }
    return ListView.separated(
      shrinkWrap: true,
      itemCount: visible.length,
      separatorBuilder: (_, __) => Divider(height: 1, color: Colors.black12),
      itemBuilder: (context, i) {
        final p = visible[i];
        final inFamily = _alreadyIn.contains(p.id);
        final checked = inFamily || _selected.contains(p.id);
        return InkWell(
          onTap: inFamily
              ? null
              : () => setState(() {
                    if (!_selected.remove(p.id)) _selected.add(p.id);
                  }),
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 8.h),
            child: Row(
              children: [
                ClipOval(
                  child: SizedBox(
                    width: 40.r,
                    height: 40.r,
                    child: p.picture.isEmpty
                        ? Container(
                            color: AppColors.fillColor,
                            child: Icon(Icons.person,
                                color: AppColors.greyColor, size: 22.r))
                        : AppRemoteImage(
                            url: p.picture,
                            width: 40.r,
                            height: 40.r,
                            fit: BoxFit.cover,
                            errorWidget: Image.asset(AppImages.logo,
                                width: 40.r, height: 40.r, fit: BoxFit.cover),
                          ),
                  ),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 14.sp, fontWeight: FontWeight.w500)),
                      if (inFamily)
                        Text('Already in family',
                            style: TextStyle(
                                fontSize: 11.sp, color: AppColors.greyColor))
                      else if (p.username.isNotEmpty)
                        Text('@${p.username}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 11.sp, color: AppColors.color8C8C8C)),
                    ],
                  ),
                ),
                Checkbox(
                  value: checked,
                  activeColor: inFamily
                      ? AppColors.greyColor
                      : AppColors.primaryColor,
                  onChanged: inFamily
                      ? null
                      : (_) => setState(() {
                            if (!_selected.remove(p.id)) _selected.add(p.id);
                          }),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
