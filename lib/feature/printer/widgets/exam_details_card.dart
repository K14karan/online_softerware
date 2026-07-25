import 'package:flutter/material.dart';

import 'detail_item.dart';

class ExamDetailsCard extends StatelessWidget {
  final bool completed;

  const ExamDetailsCard({super.key, required this.completed});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xff202C3F),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white30),
      ),
      child: Column(
        children: [
          DetailItem(
            title: "UPSC Civil Services Prelims 2026",
            completed: completed,
          ),
          DetailItem(title: "General Studies - Paper 1", completed: completed),
          DetailItem(title: "UPSC Duration : 2 Hours", completed: completed),

          DetailItem(
            title: "Candidate ID : 2026UPSC23456",
            completed: completed,
          ),

          DetailItem(title: "4 Jun 2026", completed: completed),

          DetailItem(title: "CandidateId=2026UPSC05", completed: completed),
          DetailItem(title: "4 July 2026", completed: completed),
        ],
      ),
    );
  }
}
