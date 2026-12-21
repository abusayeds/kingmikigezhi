import 'package:event_sharing/utils/app_images.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../base/app_remote_image.dart';
import '../../base/custom_text.dart';

/// Square picture tile with the name over a dark gradient. Used at every
/// level of the Categories drill-down so each level looks the same.
class CategoryTile extends StatelessWidget {
  final String name;
  final String? imageUrl;
  final VoidCallback onTap;

  const CategoryTile({
    super.key,
    required this.name,
    required this.imageUrl,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Card(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.r),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16.r),
                child: AppRemoteImage(
                  url: imageUrl,
                  fit: BoxFit.cover,
                  errorWidget: Container(
                    color: const Color(0xffedf2f4),
                    padding: EdgeInsets.all(24.w),
                    child: Image.asset(AppImages.logo, fit: BoxFit.contain),
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(16.r),
                    bottomRight: Radius.circular(16.r),
                  ),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withOpacity(0.7),
                    ],
                  ),
                ),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                  child: CustomText(
                    text: name,
                    fontWeight: FontWeight.w500,
                    color: Colors.white,
                    maxline: 2,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
