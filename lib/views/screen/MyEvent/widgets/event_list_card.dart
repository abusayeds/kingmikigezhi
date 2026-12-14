import 'package:event_sharing/views/base/event_cover_image.dart';
import 'package:event_sharing/helpers/event_actions.dart';
import 'package:event_sharing/helpers/personal_history.dart';
import 'package:event_sharing/helpers/route.dart';
import 'package:event_sharing/models/event_model.dart';
import 'package:event_sharing/utils/app_colors.dart';
import 'package:event_sharing/utils/app_icons.dart';
import 'package:event_sharing/utils/style.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

/// Event card used by the Event tabs (Today / Upcoming / History) and
/// My Event.
///
/// The "..." actions button sits on the bottom line, next to the History
/// line, so it never covers the Deadline. History is shown only when the
/// viewer has their own previous-event record on the event (see
/// [personalHistoryLabel]); otherwise nothing is shown there.
class EventListCard extends StatelessWidget {
  final EventModel event;

  /// Passed to [EventMoreMenuButton] (My Event lists the user's own events).
  final bool forceOwnerActions;

  const EventListCard({
    super.key,
    required this.event,
    this.forceOwnerActions = false,
  });

  @override
  Widget build(BuildContext context) {
    final deadline = event.schedule?.deadline == null
        ? ''
        : DateFormat('d-M-yyyy').format(event.schedule!.deadline!);
    final cost = event.schedule?.cost;
    final history = personalHistoryLabel(event);

    return GestureDetector(
      onTap: () => Get.toNamed(AppRoutes.eventDetailsScreen, arguments: event),
      child: Container(
        margin: EdgeInsets.symmetric(vertical: 8.h),
        decoration: BoxDecoration(
          color: const Color(0xffedf2f4),
          border: Border.all(color: AppColors.colorC8D7DE, width: 1.w),
          borderRadius: BorderRadius.circular(15.r),
        ),
        padding: EdgeInsets.fromLTRB(8.w, 12.h, 8.w, 4.h),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10.r),
              child: EventCoverImage(
                url: event.coverImage,
                height: 75.0.h,
                width: 75.0.w,
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          event.eventName ?? '',
                          style:
                              AppStyles.fontSize14(fontWeight: FontWeight.w600),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      SizedBox(width: 6.w),
                      GestureDetector(
                        onTap: () => openEventInvitationPage(event),
                        child: SvgPicture.asset(
                          AppIcons.share,
                          width: 16.w,
                          height: 16.h,
                          color: Colors.blueGrey,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if ((event.schedule?.eventType ?? '').isNotEmpty)
                              _info(event.schedule!.eventType!),
                            if ((event.location ?? '').trim().isNotEmpty)
                              _info(event.location!.trim()),
                          ],
                        ),
                      ),
                      SizedBox(width: 6.w),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (cost != null) _info('Cost: \$$cost'),
                          if (deadline.isNotEmpty) _info('Deadline: $deadline'),
                        ],
                      ),
                    ],
                  ),
                  // Bottom line: History (when the user has one) and the
                  // actions button.
                  Row(
                    children: [
                      Expanded(
                        child: history == null
                            ? const SizedBox.shrink()
                            : _info(history, color: AppColors.color808080),
                      ),
                      // Short row: without this the menu's 48px tap area
                      // leaves an empty band at the bottom of the card.
                      SizedBox(
                        height: 28.h,
                        width: 40.w,
                        child: EventMoreMenuButton(
                          event: event,
                          iconColor: AppColors.greyColor,
                          forceOwnerActions: forceOwnerActions,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _info(String text, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3.0),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SvgPicture.asset(AppIcons.dotIconForFamily),
          SizedBox(width: 4.w),
          Flexible(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 8.sp,
                color: color ?? AppColors.color414141,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
