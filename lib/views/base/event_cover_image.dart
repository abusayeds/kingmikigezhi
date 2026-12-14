import 'package:event_sharing/utils/app_colors.dart';
import 'package:event_sharing/utils/app_images.dart';
import 'package:event_sharing/views/base/app_remote_image.dart';
import 'package:flutter/material.dart';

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
/// logo, centred and uncropped, on a light background.
class EventCoverImage extends StatelessWidget {
  final String? url;
  final double? width;
  final double? height;

  const EventCoverImage({
    super.key,
    required this.url,
    this.width,
    this.height,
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
      color: AppColors.colorEDF2F4,
      alignment: Alignment.center,
      child: FractionallySizedBox(
        widthFactor: 0.8,
        heightFactor: 0.8,
        child: Image.asset(AppImages.logo, fit: BoxFit.contain),
      ),
    );
  }
}
