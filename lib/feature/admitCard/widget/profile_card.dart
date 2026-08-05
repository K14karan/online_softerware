import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';


import '../../../core/constant/app_colors.dart';
import '../model/candidate_model.dart';


class ProfileCard extends StatelessWidget {
  final CandidateModel candidate;

  const ProfileCard({
    super.key,
    required this.candidate,
  });

  Widget chip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white),
      ),
      child: Text(
        text,
        style: const TextStyle(color: Colors.white),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white24),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 42,
            backgroundColor: Colors.blueGrey.shade800,
            backgroundImage: candidate.image.startsWith("http")
                ? NetworkImage(candidate.image)
                : null,
            child: candidate.image.isEmpty || !candidate.image.startsWith("http")
                ? const Icon(Icons.person, size: 42, color: Colors.white)
                : null,
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  candidate.name,
                  style:  TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize:80.sp,
                  ),
                ),
                const SizedBox(height: 10),
                chip("Roll No: ${candidate.rollNo}",

                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    chip(candidate.category),
                    const SizedBox(width: 10),
                    chip(candidate.gender),
                  ],
                )
              ],
            ),
          )
        ],
      ),
    );
  }
}