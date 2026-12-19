import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import 'package:intl/intl.dart';

import 'package:dealker_app/core/theme/app_colors.dart';
import 'package:dealker_app/features/cart/presentation/widgets/cart_ui.dart';

class BirthdayBanner extends StatelessWidget {
  const BirthdayBanner({
    required this.birthday,
    required this.onTap,
    super.key,
  });

  final DateTime? birthday;

  /// Opens Edit profile, where the birthday is filled in and saved.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final saved = birthday;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20.r),
      child: Ink(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: <Color>[Color(0xFFFFF1F4), Colors.white],
          ),
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(color: AppColors.brandRose.withValues(alpha: .25)),
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      saved == null ? 'Add your birthday' : 'Your birthday',
                      style: jakarta(15.5.sp),
                    ),
                    Gap(3.h),
                    Text(
                      saved == null
                          ? 'Optional · get a surprise on your day'
                          : DateFormat('dd MMM yyyy').format(saved),
                      style: dm(12.5.sp, color: AU.muted),
                    ),
                  ],
                ),
              ),
              CartArtImage(CartArt.cake, size: 50.w, float: true),
            ],
          ),
        ),
      ),
    );
  }
}
