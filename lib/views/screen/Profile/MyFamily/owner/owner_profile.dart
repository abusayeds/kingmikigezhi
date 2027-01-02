import 'package:event_sharing/controllers/auth_controller.dart';
import 'package:event_sharing/views/screen/Profile/MyFamily/owner/transfer_ownership_screen.dart';
import 'package:event_sharing/utils/app_images.dart';
import 'package:event_sharing/utils/relationship_label.dart';
import 'package:event_sharing/views/base/app_remote_image.dart';
import 'package:event_sharing/controllers/family_controller.dart';
import 'package:event_sharing/helpers/route.dart';
import 'package:event_sharing/models/family_model.dart';
import 'package:event_sharing/utils/app_colors.dart';
import 'package:event_sharing/utils/app_icons.dart';
import 'package:event_sharing/utils/style.dart';
import 'package:event_sharing/views/base/skeletons.dart';
import 'package:flutter/material.dart';
import 'package:event_sharing/views/base/custom_button.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';

class OwnerMemberAddScreen extends StatefulWidget {
  final String? familyId;
  const OwnerMemberAddScreen({super.key, this.familyId});

  @override
  State<OwnerMemberAddScreen> createState() => _OwnerMemberAddScreenState();
}

class _OwnerMemberAddScreenState extends State<OwnerMemberAddScreen> {
  late FamilyController _familyController;
  final TextEditingController _searchController = TextEditingController();
  final RxString _searchQuery = ''.obs;

  @override
  void initState() {
    super.initState();
    _familyController = Get.find<FamilyController>();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Name / username / email wise filter (case-insensitive).
  List<FamilyMemberModel> get _visibleOwners {
    final query = _searchQuery.value.trim().toLowerCase();
    final all = _familyController.familyOwners;
    if (query.isEmpty) return all.toList();
    return all.where((member) {
      final first = member.user?.firstName ?? '';
      final last = member.user?.lastName ?? '';
      final username = member.user?.username ?? '';
      final email = member.user?.email ?? '';
      return '$first $last'.toLowerCase().contains(query) ||
          username.toLowerCase().contains(query) ||
          email.toLowerCase().contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            SizedBox(height: 20.h),
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Container(
                height: 50,
                decoration: BoxDecoration(
                  color: AppColors.colorEDF2F4,
                  borderRadius: BorderRadius.all(Radius.circular(8.r)),
                  border: Border.all(color: AppColors.primaryColor, width: 1.0),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: TextField(
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    onChanged: (value) => _searchQuery.value = value,
                    decoration: InputDecoration(
                      hintText: 'Search Name',
                      hintStyle: TextStyle(color: AppColors.greyColor),
                      border: InputBorder.none,
                      suffixIcon: Obx(
                        () => _searchQuery.value.isEmpty
                            ? Icon(Icons.search, color: AppColors.primaryColor)
                            : InkWell(
                                onTap: () {
                                  _searchController.clear();
                                  _searchQuery.value = '';
                                  FocusScope.of(context).unfocus();
                                },
                                child: Icon(Icons.close,
                                    color: AppColors.primaryColor),
                              ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Obx(() {
              if (_familyController.isLoading.value) {
                return Padding(
                  padding: EdgeInsets.all(20.h),
                  child: const ConnectionListSkeleton(itemCount: 4),
                );
              }

              final owners = _visibleOwners;

              if (owners.isEmpty) {
                final isSearching = _searchQuery.value.trim().isNotEmpty;
                return Center(
                  child: Padding(
                    padding: EdgeInsets.all(20.h),
                    child: Column(
                      children: [
                        Icon(isSearching ? Icons.search_off : Icons.person_off,
                            size: 50.h, color: AppColors.greyColor),
                        SizedBox(height: 10.h),
                        Text(
                          isSearching
                              ? 'No owner matches "${_searchQuery.value.trim()}"'
                              : 'No owners found',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.greyColor,
                            fontSize: 16.sp,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return ListView.builder(
                itemCount: owners.length,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemBuilder: (context, index) {
                  final member = owners[index];
                  return Padding(
                    padding:
                        EdgeInsets.symmetric(vertical: 8.h, horizontal: 8.w),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        color: AppColors.colorD9A951,
                      ),
                      child: _notification(
                        member.user != null
                            ? '${member.user!.firstName} ${member.user!.lastName}'
                            : '',
                        member.user?.email ?? '',
                        member.createdAt,
                        member.user?.profilePicture ?? '',
                        relationshipLabel(member.relationShip),
                        userId: member.userId,
                        familyMemberId: member.id,
                      ),
                    ),
                  );
                },
              );
            }),
            // Transfer Ownership: only an owner of this family sees it.
            Obx(() {
              final me = _myUserId();
              final isOwner = me.isNotEmpty &&
                  _familyController.familyOwners.any((o) => o.userId == me);
              final familyId = widget.familyId ?? '';
              if (!isOwner || familyId.isEmpty) return const SizedBox.shrink();
              return Padding(
                padding: EdgeInsets.fromLTRB(8.w, 16.h, 8.w, 24.h),
                child: CustomButton(
                  onTap: () => Get.to(
                      () => TransferOwnershipScreen(familyId: familyId)),
                  icon: Icons.swap_horiz,
                  text: 'Transfer Ownership',
                  textColor: Colors.white,
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  String _myUserId() {
    try {
      return (Get.find<AuthController>().userProfile.value?['id'] ?? '')
          .toString();
    } catch (_) {
      return '';
    }
  }

  //=========================>>>>> Delete Custom BottomSheet    <<<================================
  Future<bool?> _showCustomBottomSheet(
      BuildContext context, String memberName) {
    return showModalBottomSheet<bool>(
      context: context,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(40.r),
        ),
      ),
      builder: (BuildContext context) {
        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(40.r),
              topRight: Radius.circular(40.r),
            ),
            color: AppColors.backgroundColor,
          ),
          child: SafeArea(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 10.w),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(height: 16.h),
                  Container(
                    height: 3.h,
                    width: 38.w,
                    color: const Color(0xFF4C7E95),
                  ),
                  SizedBox(height: 16.h),
                  Divider(thickness: 1.w, color: AppColors.primaryColor),
                  SizedBox(height: 20.h),
                  Text("Remove owner",
                      style: AppStyles.fontSize20(
                          color: AppColors.blackColor,
                          fontWeight: FontWeight.w600)),
                  SizedBox(height: 6.h),
                  // Client comment 12-31: exact wording for removing an owner.
                  Text(
                    "Are you sure you want to remove the owner?",
                    textAlign: TextAlign.center,
                    style: AppStyles.fontSize18(color: AppColors.borderColor),
                  ),
                  SizedBox(height: 20.h),
                  Row(
                    children: [
                      Expanded(
                        child: CustomButton(
                          onTap: () => Get.back(),
                          text: 'Cancel',
                          color: AppColors.colorEDF2F4,
                          borderColor: AppColors.buttonColor,
                          textColor: Colors.black,
                        ),
                      ),
                      SizedBox(width: 16.w),
                      Expanded(
                        child: CustomButton(
                          onTap: () => Navigator.of(context).pop(true),
                          text: 'Yes',
                          textColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 10.h),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  _notification(
    String title,
    String email,
    DateTime time,
    String imageUrl,
    String relation, {
    String? userId,
    String? familyMemberId,
  }) {
    return Dismissible(
      key: Key(familyMemberId ?? title),
      direction: DismissDirection.endToStart,
      background: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(21.r),
          color: AppColors.colorD9A951,
        ),
        alignment: Alignment.centerRight,
        padding: EdgeInsets.only(right: 26.w),
        child: SvgPicture.asset(AppIcons.deleteIcon),
      ),
      // Use confirmDismiss to show confirmation dialog
      confirmDismiss: (direction) async {
        final bool? result = await _showCustomBottomSheet(context, title);
        return result ?? false; // Return true to dismiss, false to cancel
      },
      // onDismissed is called only when the item is actually dismissed
      onDismissed: (direction) async {
        if (widget.familyId != null && userId != null) {
          await _familyController.removeFamilyMember(
            familyId: widget.familyId!,
            userId: userId,
          );
        }
      },
      child: GestureDetector(
        onTap: () {
          final owner = _familyController.familyOwners.firstWhere(
            (o) => '${o.user?.firstName} ${o.user?.lastName}' == title,
            orElse: () => _familyController.familyOwners.first,
          );
          Get.toNamed(AppRoutes.ownerProfileDetailsScreen,
              arguments: {'userId': owner.userId});
        },
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.colorEDF2F4,
            borderRadius: BorderRadius.circular(17.r),
            border: Border.all(color: Colors.black12, width: 1.0),
          ),
          padding: EdgeInsets.symmetric(vertical: 12.h, horizontal: 16.w),
          child: Stack(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // AppRemoteImage also renders SVG avatars (the default picture is
                  // an SVG) and falls back to the logo if the image fails.
                  ClipOval(
                    child: Container(
                      width: 60.r,
                      height: 60.r,
                      color: AppColors.colorEDF2F4,
                      child: imageUrl.isEmpty
                          ? Icon(Icons.person,
                              size: 30.r, color: AppColors.greyColor)
                          : AppRemoteImage(
                              url: imageUrl,
                              width: 60.r,
                              height: 60.r,
                              fit: BoxFit.cover,
                              errorWidget: Image.asset(AppImages.logo,
                                  width: 60.r, height: 60.r, fit: BoxFit.cover),
                            ),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                              fontWeight: FontWeight.w500, fontSize: 16.sp),
                        ),
                        SizedBox(height: 4.h),
                        Row(
                          children: [
                            SvgPicture.asset(AppIcons.dotIconForFamily,
                                width: 5.w, height: 5.h),
                            SizedBox(width: 4.w),
                            Expanded(
                              child: Text(
                                email.isNotEmpty ? email : 'N/A',
                                style: TextStyle(
                                    fontWeight: FontWeight.w400,
                                    fontSize: 12.sp),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  //
  // _notification(
  //     String name,
  //     DateTime time,
  //     String shorDescription,
  //     ) {
  //   return Dismissible(
  //     key: Key(name),
  //     direction: DismissDirection.endToStart,
  //     background: Container(
  //       decoration: BoxDecoration(
  //         borderRadius: BorderRadius.circular(20.r),
  //         color: AppColors.colorD9A951,
  //       ),
  //       alignment: Alignment.centerRight,
  //       padding: EdgeInsets.only(right: 26.w),
  //       child: SvgPicture.asset(AppIcons.deleteIcon),
  //     ),
  //     onDismissed: (direction) async {
  //
  //       final bool? result = await _showCustomBottomSheet(context, name!);
  //       shouldRemove = result ?? false;
  //       return shouldRemove;
  //     },
  //     child: Container(
  //       padding: EdgeInsets.symmetric(vertical: 8.h, horizontal: 8.w),
  //       decoration: BoxDecoration(
  //           borderRadius: BorderRadius.circular(17.7.r),
  //           color: AppColors.colorEDF2F4
  //       ),
  //       child: Column(
  //         children: [
  //           Padding(
  //             padding: const EdgeInsets.all(8.0),
  //             child: Row(
  //               mainAxisAlignment: MainAxisAlignment.start,
  //               children: [
  //                 Expanded(
  //                   child: Column(
  //                     mainAxisSize: MainAxisSize.min,
  //                     crossAxisAlignment: CrossAxisAlignment.start,
  //                     children: [
  //                       // Title
  //                       CustomText(
  //                         text: title,
  //                         fontsize: 18.h,
  //                         color: AppColors.color414141,
  //                         fontWeight: FontWeight.w500,
  //                       ),
  //                       Align(
  //                         alignment: Alignment.centerLeft,
  //                         child: CustomText(
  //                           top: 2.h,
  //                           text: TimeAgo.format(time),
  //                           fontsize: 14.sp,
  //                           fontWeight: FontWeight.w400,
  //                           color: AppColors.color414141,
  //                         ),
  //                       ),
  //                     ],
  //                   ),
  //                 ),
  //               ],
  //             ),
  //           ),
  //         ],
  //       ),
  //     ),
  //   );
  // }
}
