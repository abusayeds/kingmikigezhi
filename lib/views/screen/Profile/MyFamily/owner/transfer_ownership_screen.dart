import 'package:event_sharing/controllers/auth_controller.dart';
import 'package:event_sharing/controllers/family_controller.dart';
import 'package:event_sharing/models/family_model.dart';
import 'package:event_sharing/utils/app_colors.dart';
import 'package:event_sharing/utils/app_images.dart';
import 'package:event_sharing/utils/style.dart';
import 'package:event_sharing/views/base/app_remote_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

/// "Transfer family Ownership to": pick a family member (searchable); after
/// confirming, they become the owner and the current owner becomes a member.
class TransferOwnershipScreen extends StatefulWidget {
  final String familyId;
  const TransferOwnershipScreen({super.key, required this.familyId});

  @override
  State<TransferOwnershipScreen> createState() =>
      _TransferOwnershipScreenState();
}

class _TransferOwnershipScreenState extends State<TransferOwnershipScreen> {
  final FamilyController _familyController = Get.find<FamilyController>();
  final TextEditingController _search = TextEditingController();
  String _query = '';
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _familyController.fetchFamilyMembers(widget.familyId,
        showErrorToast: false);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String get _myId {
    try {
      return (Get.find<AuthController>().userProfile.value?['id'] ?? '')
          .toString();
    } catch (_) {
      return '';
    }
  }

  static String _dash(String? v) {
    final t = (v ?? '').trim();
    return t.isEmpty ? '-' : t;
  }

  String _nameOf(FamilyMemberModel m) {
    final n = '${m.user?.firstName ?? ''} ${m.user?.lastName ?? ''}'.trim();
    return n.isEmpty ? _dash(m.user?.username) : n;
  }

  List<FamilyMemberModel> get _candidates {
    final me = _myId;
    final q = _query.trim().toLowerCase();
    return _familyController.familyMembers.where((m) {
      if (m.userId == me) return false;
      if (q.isEmpty) return true;
      return _nameOf(m).toLowerCase().contains(q) ||
          (m.user?.email ?? '').toLowerCase().contains(q) ||
          (m.user?.username ?? '').toLowerCase().contains(q);
    }).toList();
  }

  Future<void> _confirm(FamilyMemberModel m) async {
    final yes = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: AppColors.backgroundColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(24.w, 12.h, 24.w, 20.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40.w,
                height: 4.h,
                decoration: BoxDecoration(
                  color: AppColors.primaryColor,
                  borderRadius: BorderRadius.circular(4.r),
                ),
              ),
              SizedBox(height: 24.h),
              Text(
                'Are you sure to give ownership to\n${_nameOf(m)} ?',
                textAlign: TextAlign.center,
                style: AppStyles.fontSize16(color: AppColors.primaryColor),
              ),
              SizedBox(height: 24.h),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(ctx).pop(false),
                      style: OutlinedButton.styleFrom(
                        minimumSize: Size(double.infinity, 48.h),
                        side: BorderSide(color: AppColors.primaryColor),
                        backgroundColor: AppColors.fillColor,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(100.r)),
                      ),
                      child: Text('Cancel',
                          style: TextStyle(color: AppColors.primaryColor)),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(ctx).pop(true),
                      style: ElevatedButton.styleFrom(
                        minimumSize: Size(double.infinity, 48.h),
                        backgroundColor: AppColors.primaryColor,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(100.r)),
                      ),
                      child: const Text('Yes',
                          style: TextStyle(color: Colors.white)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (yes != true || !mounted) return;
    setState(() => _sending = true);
    final ok = await _familyController.transferOwnership(
      familyId: widget.familyId,
      newOwnerUserId: m.userId,
    );
    if (!mounted) return;
    setState(() => _sending = false);
    if (ok) Navigator.of(context).pop(true);
  }

  Widget _info(String label, String value) {
    return Padding(
      padding: EdgeInsets.only(top: 4.h),
      child: Row(
        children: [
          Container(
            width: 6.w,
            height: 6.w,
            decoration: BoxDecoration(
                color: AppColors.primaryColor, shape: BoxShape.circle),
          ),
          SizedBox(width: 6.w),
          Flexible(
            child: Text(
              '$label: $value',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11.sp, color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(FamilyMemberModel m) {
    final pic = m.user?.profilePicture ?? '';
    return InkWell(
      onTap: _sending ? null : () => _confirm(m),
      borderRadius: BorderRadius.circular(12.r),
      child: Container(
        margin: EdgeInsets.only(bottom: 10.h),
        padding: EdgeInsets.all(12.w),
        decoration: BoxDecoration(
          color: AppColors.fillColor,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(color: AppColors.colorC8D7DE),
        ),
        child: Row(
          children: [
            ClipOval(
              child: SizedBox(
                width: 52.w,
                height: 52.w,
                child: pic.isNotEmpty
                    ? AppRemoteImage(url: pic, fit: BoxFit.cover)
                    : Image.asset(AppImages.logo, fit: BoxFit.cover),
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_nameOf(m),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 15.sp, fontWeight: FontWeight.w600)),
                  _info('Phone', _dash(m.user?.phoneNumber)),
                  _info('Email', _dash(m.user?.email)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios, color: Colors.black, size: 18.w),
          onPressed: () => Navigator.of(context).pop(),
        ),
        centerTitle: true,
        title: Text('Transfer family Ownership to',
            style: TextStyle(fontSize: 17.sp, fontWeight: FontWeight.w600)),
      ),
      body: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
        child: Column(
          children: [
            Container(
              height: 48.h,
              padding: EdgeInsets.symmetric(horizontal: 12.w),
              decoration: BoxDecoration(
                color: AppColors.colorEDF2F4,
                borderRadius: BorderRadius.circular(8.r),
                border: Border.all(color: AppColors.primaryColor),
              ),
              child: TextField(
                controller: _search,
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: 'Search Member',
                  hintStyle: TextStyle(color: AppColors.greyColor),
                  border: InputBorder.none,
                  suffixIcon:
                      Icon(Icons.search, color: AppColors.primaryColor),
                ),
              ),
            ),
            SizedBox(height: 12.h),
            Expanded(
              child: Obx(() {
                final list = _candidates;
                if (_familyController.isLoading.value && list.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (list.isEmpty) {
                  return Center(
                    child: Text(
                      _query.trim().isEmpty
                          ? 'No other family member yet'
                          : 'No member matches "${_query.trim()}"',
                      style: TextStyle(color: AppColors.greyColor),
                    ),
                  );
                }
                return ListView.builder(
                  itemCount: list.length,
                  itemBuilder: (_, i) => _card(list[i]),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}
