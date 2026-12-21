import 'package:event_sharing/helpers/route.dart';
import 'package:event_sharing/utils/app_colors.dart';
import 'package:event_sharing/utils/app_icons.dart';

import 'package:event_sharing/utils/style.dart';
import 'package:event_sharing/views/base/custom_text.dart';
import 'package:event_sharing/views/base/pull_to_refresh.dart';
import 'package:event_sharing/views/base/skeletons.dart';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';

import 'controller/applied_event_controller.dart';
import 'widgets/event_list_card.dart';

class AppliedSearchEventListScreen extends StatefulWidget {
  const AppliedSearchEventListScreen({super.key});

  @override
  State<AppliedSearchEventListScreen> createState() => _AppliedSearchEventListScreenState();
}

class _AppliedSearchEventListScreenState extends State<AppliedSearchEventListScreen> {
  final AppliedEventController controller = Get.put(AppliedEventController());
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Always refresh so Apply → this screen shows the newest application.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.fetchAppliedEvents();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading:  IconButton(
          icon: Icon(Icons.arrow_back_ios,
              color: Colors.black, size: 18.w),
          onPressed: () {
            Get.back();
          },
        ),
        title: CustomText(
          text: 'Applied Event',
          fontWeight: FontWeight.bold,
          fontsize: 18.sp,
        ),
        centerTitle: true,
      ),
      body: Padding(
        padding:  EdgeInsets.symmetric(horizontal: 24.w,vertical: 10),
        child: Column(
          children: [
            //==============================> Create Event Button <=======================
            _searchBar(),
            SizedBox(height: 16.h),
            Obx(() => Row(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text('Total Event :',style: AppStyles.fontSize16(fontWeight: FontWeight.w600)),
                          Padding(
                            padding:   EdgeInsets.only(top: 1.8.h),
                            child: Text('  ${controller.totalEvents.value}',style: AppStyles.fontSize12()),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text('Total Cost :',style: AppStyles.fontSize16(fontWeight: FontWeight.w600)),
                          Padding(
                            padding:   EdgeInsets.only(top: 1.8.h),
                            child: Text('  ${controller.totalCost.value}',style: AppStyles.fontSize12()),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            )),

            //=================================> Event List view <========================
            Expanded(
              child: Obx(() {
                if (controller.isLoading.value &&
                    controller.appliedEvents.isEmpty) {
                  return const EventListSkeleton();
                }
                if (controller.appliedEvents.isEmpty) {
                  return PullToRefresh.empty(
                    onRefresh: () => controller.fetchAppliedEvents(),
                    child: const Center(child: Text("No applied events found")),
                  );
                }
                return PullToRefresh(
                  onRefresh: () => controller.fetchAppliedEvents(),
                  child: ListView.builder(
                  physics: PullToRefresh.alwaysScrollable(),
                  itemCount: controller.appliedEvents.length,
                  itemBuilder: (context, index) {
                    final appliedEvent = controller.appliedEvents[index];
                    final event = appliedEvent.event;
                    return EventListCard(event: event);
                  },
                ),
                );
              }),
            )
          ],
        ),
      ),
    );
  }
  //============================> Search Bar Section <=================================
  _searchBar() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        Expanded(
          child: TextFormField(
            controller: _searchController,
            decoration: InputDecoration(
              filled: true,
              fillColor: AppColors.fillColor,
              contentPadding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
              hintText: "Search Event",
              hintStyle: AppStyles.fontSize14(color: AppColors.greyColor),
              suffixIcon: Padding(
                padding: EdgeInsets.symmetric(horizontal: 8.w),
                child: SvgPicture.asset(
                  AppIcons.search,
                  width: 24.w,
                  height: 24.h,
                ),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8.r),
                borderSide: BorderSide(color: AppColors.primaryColor),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8.r),
                borderSide: BorderSide(color: AppColors.primaryColor),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8.r),
                borderSide: BorderSide(color: AppColors.primaryColor, width: 2.w),
              ),
            ),
          ),
        ),
        SizedBox(width: 18.w),
        GestureDetector(
          onTap: () {
            Get.toNamed(AppRoutes.filterScreen);
          },
          child: Container(
            height: 53.h,
            width: 53.h,
            decoration: BoxDecoration(
              color: AppColors.fillColor,
              borderRadius: BorderRadius.circular(10.r),
              border: Border.all(width: 1.w, color: AppColors.primaryColor),
            ),
            child: Center(
              child: SvgPicture.asset(
                AppIcons.filterIcon,
                width: 24.w,
                height: 24.h,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
