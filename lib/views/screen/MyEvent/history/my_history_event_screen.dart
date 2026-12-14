import 'package:event_sharing/views/screen/MyEvent/widgets/event_list_card.dart';
import 'package:event_sharing/views/base/custom_text_field.dart';
import 'package:event_sharing/views/base/pull_to_refresh.dart';
import 'package:event_sharing/views/base/skeletons.dart';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';

import '../../../../../helpers/route.dart';
import '../../../../../utils/app_colors.dart';
import '../../../../../utils/app_icons.dart';
import '../../../../../controllers/home_controller.dart';
import '../../../../../models/event_model.dart';


class MyHistoryEventScreen extends StatefulWidget {
  const MyHistoryEventScreen({super.key});

  @override
  State<MyHistoryEventScreen> createState() => _MyHistoryEventScreenState();
}

class _MyHistoryEventScreenState extends State<MyHistoryEventScreen> {
  final HomeController _homeController = Get.find<HomeController>();
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _homeController.fetchHistoryEvents();
    _scrollController.addListener(() {
      if (_scrollController.position.pixels == _scrollController.position.maxScrollExtent) {
        _homeController.fetchHistoryEvents(isLoadMore: true);
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding:  EdgeInsets.symmetric(horizontal: 24.w,vertical: 10),
        child: Column(
          children: [
            //==============================> Create Event Button <=======================
            _searchBar(),
            SizedBox(height: 16.h),
            //=================================> Event List view <========================
            Expanded(
              child: Obx(() {
                if (_homeController.isLoadingHistory.value && _homeController.historyEvents.isEmpty) {
                  return const EventListSkeleton();
                }
                if (_homeController.historyEvents.isEmpty) {
                  return PullToRefresh.empty(
                    onRefresh: () => _homeController.fetchHistoryEvents(force: true),
                    child: const Center(child: Text("No history events")),
                  );
                }
                return PullToRefresh(
                  onRefresh: () => _homeController.fetchHistoryEvents(force: true),
                  child: ListView.builder(
                  controller: _scrollController,
                  physics: PullToRefresh.alwaysScrollable(),
                  itemCount: _homeController.historyEvents.length + (_homeController.historyHasNext.value ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == _homeController.historyEvents.length) {
                      return const ListLoadMoreSkeleton();
                    }
                    final EventModel event = _homeController.historyEvents[index];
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
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        SizedBox(
          width: 271.w,
          child: CustomTextField(
            controller: _searchController,
            contenpaddingHorizontal: 12.w,
            contenpaddingVertical: 12.h,
            hintText: "Search Event",
            onFieldSubmitted: (value) {
              if (value.isNotEmpty) {
                Get.toNamed(AppRoutes.searchEventScreen,
                    arguments: {'searchTerm': value});
              }
            },
            sufixicons: Padding(
              padding: EdgeInsets.symmetric(horizontal: 8.w),
              child: GestureDetector(
                onTap: () {
                  if (_searchController.text.isNotEmpty) {
                    Get.toNamed(AppRoutes.searchEventScreen,
                        arguments: {'searchTerm': _searchController.text});
                  }
                },
                child: SvgPicture.asset(
                  AppIcons.search,
                  width: 24.w,
                  height: 24.h,
                  color: AppColors.primaryColor,
                ),
              ),
            ),
          ),
        ),
        GestureDetector(
          onTap: () async {
            final result = await Get.toNamed(AppRoutes.myEventFilterScreen);
            if (result is Map && result.isNotEmpty) {
              Get.toNamed(
                AppRoutes.searchEventScreen,
                arguments: Map<String, dynamic>.from(result),
              );
            }
          },
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.fillColor,
              borderRadius: BorderRadius.circular(10.r),
              border: Border.all(width: 1.w, color: AppColors.primaryColor),
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
              child: SvgPicture.asset(
                AppIcons.filterIcon,
                width: 24.w,
                height: 24.h,
              ),
            ),
          ),
        )
      ],
    );
  }
}
