import 'package:event_sharing/helpers/app_date_format.dart';
import 'package:event_sharing/views/base/event_cover_image.dart';
import 'package:event_sharing/helpers/event_actions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../models/event_model.dart';
import '../../../utils/app_colors.dart';
import '../../../utils/app_icons.dart';

/// Upcoming event card (home screen and the Upcoming list), laid out as the
/// design: cover with a round "Start / 01 Jan" badge, bold title with share,
/// two columns of dotted details, and the "..." menu on its own last line.
class EventCard extends StatelessWidget {
  final EventModel? eventModel;
  const EventCard({super.key, this.eventModel});

  /// "Onsite" -> "Onsite Event"; values already ending in "Event" stay.
  static String _typeLabel(String? type) {
    final t = (type ?? '').trim();
    if (t.isEmpty) return 'Onsite Event';
    return t.toLowerCase().endsWith('event') ? t : '$t Event';
  }

  static String _costLabel(String? cost) {
    final raw = (cost ?? '').trim();
    final value = num.tryParse(raw);
    if (value == null) return raw.isEmpty ? 'Cost-0' : 'Cost-$raw';
    final text = value == value.roundToDouble()
        ? value.toInt().toString()
        : value.toString();
    return 'Cost-$text';
  }

  @override
  Widget build(BuildContext context) {
    final schedule = eventModel?.schedule;
    final startDate = schedule?.registrationDate != null
        ? AppDateFormat.date(schedule!.registrationDate!)
        : '';
    final deadline = schedule?.deadline != null
        ? AppDateFormat.date(schedule!.deadline!)
        : '';
    final location = (eventModel?.location ?? '').trim();

    return Card(
      clipBehavior: Clip.antiAlias,
      color: const Color(0xffedf2f4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24.r),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(8.w, 8.h, 8.w, 2.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20.r),
                    child: SizedBox.expand(
                      child: EventCoverImage(
                        url: eventModel?.coverImage,
                        width: double.infinity,
                        height: double.infinity,
                        borderRadius: 20.r,
                      ),
                    ),
                  ),
                  if (startDate.isNotEmpty)
                    Positioned(
                      right: 8.w,
                      top: 8.h,
                      child: _startBadge(startDate),
                    ),
                ],
              ),
            ),
            SizedBox(height: 8.h),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 4.w),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      eventModel?.eventName ?? '',
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w600,
                        fontSize: 14.sp,
                        color: const Color(0xFF111111),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  SizedBox(width: 8.w),
                  GestureDetector(
                    onTap: () {
                      if (eventModel != null) {
                        handleEventMenuAction('share', eventModel!);
                      }
                    },
                    child: SvgPicture.asset(
                      AppIcons.share,
                      color: AppColors.primaryColor,
                      height: 18.h,
                      width: 18.w,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 6.h),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 4.w),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(child: _info(_typeLabel(schedule?.eventType))),
                      SizedBox(width: 8.w),
                      Expanded(child: _info(_costLabel(schedule?.cost))),
                    ],
                  ),
                  SizedBox(height: 4.h),
                  Row(
                    children: [
                      Expanded(
                          child: _info(location.isNotEmpty ? location : '-')),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: _info(
                            'Deadline: ${deadline.isNotEmpty ? deadline : '-'}'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: SizedBox(
                height: 24.h,
                child: EventMoreMenuButton(
                  event: eventModel,
                  iconColor: AppColors.greyColor,
                  iconSize: 20,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _startBadge(String date) {
    // Pill instead of a fixed circle so any date format (Settings) fits.
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
      decoration: BoxDecoration(
        color: AppColors.primaryColor,
        border: Border.all(width: 1.w, color: Colors.white),
        borderRadius: BorderRadius.circular(30.r),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Start',
            style: GoogleFonts.poppins(
              fontSize: 9.sp,
              height: 1.2,
              color: Colors.white,
            ),
          ),
          Text(
            date,
            style: GoogleFonts.poppins(
              fontSize: 10.sp,
              height: 1.2,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  /// One detail with a small primary-coloured dot in front, as the design.
  Widget _info(String text) {
    return Row(
      children: [
        Container(
          width: 7.w,
          height: 7.w,
          decoration: BoxDecoration(
            color: AppColors.primaryColor,
            shape: BoxShape.circle,
          ),
        ),
        SizedBox(width: 6.w),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.poppins(
              color: AppColors.color414141,
              fontSize: 10.sp,
              fontWeight: FontWeight.w400,
            ),
          ),
        ),
      ],
    );
  }
}
