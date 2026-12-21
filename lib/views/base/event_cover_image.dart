import 'package:event_sharing/utils/app_colors.dart';
import 'package:event_sharing/utils/app_images.dart';
import 'package:event_sharing/views/base/app_remote_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// True when an event has no real cover photo: either no URL at all, or the
/// default the backend fills in (the dashboard logo, stored under
/// `dashboard/`). Real event photos are stored under `events/`.
bool isDefaultEventCover(String? url) {
  final value = url?.trim() ?? '';
  if (value.isEmpty || value.toLowerCase() == 'null') return true;
  final path = (Uri.tryParse(value)?.path ?? value).toLowerCase();
  return path.contains('/dashboard/') || path.startsWith('dashboard/');
}

/// Event cover photo. Events without their own photo show the full company
/// logo, centred and uncropped, on a light background inside a border.
class EventCoverImage extends StatelessWidget {
  final String? url;
  final double? width;
  final double? height;

  /// Corner radius of the default-logo border. Match the radius of the
  /// ClipRRect around this widget so the border follows the rounded corners.
  final double? borderRadius;

  const EventCoverImage({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    if (isDefaultEventCover(url)) return _logo();
    return AppRemoteImage(
      url: url,
      width: width,
      height: height,
      fit: BoxFit.cover,
      errorWidget: _logo(),
    );
  }

  Widget _logo() {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.colorEDF2F4,
        border: Border.all(color: AppColors.primaryColor, width: 1.5),
        borderRadius: BorderRadius.circular(borderRadius ?? 10.r),
      ),
      alignment: Alignment.center,
      child: FractionallySizedBox(
        widthFactor: 0.8,
        heightFactor: 0.8,
        child: Image.asset(AppImages.logo, fit: BoxFit.contain),
      ),
    );
  }
}
