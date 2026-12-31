import 'package:event_sharing/controllers/settings_controller.dart';
import 'package:event_sharing/controllers/auth_controller.dart';
import 'package:event_sharing/controllers/family_controller.dart';
import 'package:event_sharing/controllers/home_controller.dart';
import 'package:event_sharing/controllers/notification_controller.dart';
import 'package:event_sharing/helpers/route.dart';
import 'package:event_sharing/utils/app_colors.dart';
import 'package:event_sharing/utils/style.dart';

import 'package:event_sharing/views/base/pull_to_refresh.dart';
import 'package:event_sharing/views/base/skeletons.dart';
import 'package:event_sharing/views/screen/Home/InnerWidget/calender_widget.dart';
import 'package:event_sharing/views/screen/Home/InnerWidget/home_app_bar.dart';
import 'package:event_sharing/views/screen/Home/addBottomSheet/addBottomSheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../utils/app_icons.dart';
import '../../base/bottom_menu..dart';
import 'upcoming_event_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final AuthController _authController = Get.find<AuthController>();
  final HomeController _homeController = Get.find<HomeController>();
  final FamilyController _familyController = Get.find<FamilyController>();
  final NotificationController _notificationController =
      Get.find<NotificationController>();
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _authController.fetchUserProfile();
      // Date time format from Settings, used by every date on screen.
      Get.find<SettingsController>().fetchSettings();
      _homeController.fetchUpcomingEvents();
      _notificationController.getNotifications();
      _loadFamilyMembersForFilter();
    });
  }

  Future<void> _loadFamilyMembersForFilter() async {
    try {
      await _familyController.fetchFamilies(showErrorToast: false);
      if (_familyController.families.isEmpty) return;
      final familyId = _familyController.families.first.id;
      await _familyController.fetchFamilyMembers(
        familyId,
        showErrorToast: false,
      );
    } catch (_) {}
  }

  Future<void> _onRefresh() async {
    await Future.wait([
      _authController.fetchUserProfile(),
      _homeController.fetchUpcomingEvents(force: true),
      _notificationController.getNotifications(force: true),
      _loadFamilyMembersForFilter(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: customHomeAppBar(),
      bottomNavigationBar: const BottomMenu(0),
      body: PullToRefresh(
        onRefresh: _onRefresh,
        child: SingleChildScrollView(
          physics: PullToRefresh.alwaysScrollable(),
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(height: 20.h),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 24.h),
              child: _searchBar(),
            ),
            // One line: calendar filter and the + button.
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 24.h),
              child: CalendarWithDropdown(
                actions: [
                  // Who the event is for is chosen inside the Create form
                  // (Member), so only the + button sits here.
                  IconButton(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    icon: const Icon(Icons.add, size: 30),
                    onPressed: () {
                      HomePageAddBottomSheetWidget.addBottomSheet(context);
                    },
                  ),
                ],
              ),
            ),
            SizedBox(height: 16.h),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 24.h),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Upcoming Event',
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w500,
                      fontSize: 20.sp,
                      color: const Color(0xFF20353F),
                    ),
                  ),
                  InkWell(
                    onTap: () {
                      Get.toNamed(AppRoutes.upcomingEventScreen);
                    },
                    child: Text(
                      'More',
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w500,
                        fontSize: 12.sp,
                        color: const Color(0xFF414141),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.only(left: 6.w, right: 6.w),
              child: SizedBox(
                height: 275.h,
                child: Obx(() {
                  if (_homeController.isLoadingUpcoming.value &&
                      _homeController.upcomingEvents.isEmpty) {
                    return ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: 2,
                      itemBuilder: (_, __) => const EventCardSkeleton(),
                    );
                  }
                  if (_homeController.upcomingEvents.isEmpty) {
                    return const Center(child: Text("No upcoming events"));
                  }
                  return ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _homeController.upcomingEvents.length,
                    itemBuilder: (context, index) {
                      final event = _homeController.upcomingEvents[index];
                      return GestureDetector(
                        onTap: () {
                          Get.toNamed(AppRoutes.eventDetailsScreen,
                              arguments: event);
                        },
                        child: SizedBox(
                          width: 369.w,
                          child: EventCard(eventModel: event),
                        ),
                      );
                    },
                  );
                }),
              ),
            ),
            SizedBox(height: 30.h),
          ],
        ),
        ),
      ),
    );
  }

  Widget _searchBar() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        Expanded(
          child: TextFormField(
            controller: _searchController,
            onFieldSubmitted: (value) {
              if (value.isNotEmpty) {
                Get.toNamed(AppRoutes.searchEventScreen,
                    arguments: {'searchTerm': value});
              }
            },
            decoration: InputDecoration(
              filled: true,
              fillColor: AppColors.fillColor,
              contentPadding:
                  EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
              hintText: "Search Event",
              hintStyle: AppStyles.fontSize14(color: AppColors.greyColor),
              suffixIcon: IconButton(
                onPressed: () {
                  final term = _searchController.text.trim();
                  if (term.isNotEmpty) {
                    Get.toNamed(AppRoutes.searchEventScreen,
                        arguments: {'searchTerm': term});
                  }
                },
                icon: SvgPicture.asset(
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
                borderSide:
                    BorderSide(color: AppColors.primaryColor, width: 2.w),
              ),
            ),
          ),
        ),
        SizedBox(width: 18.w),
        GestureDetector(
          onTap: () async {
            final result = await Get.toNamed(AppRoutes.filterScreen);
            if (result != null) {
              Get.toNamed(AppRoutes.searchEventScreen, arguments: result);
            }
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
