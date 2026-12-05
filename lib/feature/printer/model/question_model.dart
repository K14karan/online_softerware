import 'package:online_exam/feature/admitCard/model/candidate_model.dart';

class QuestionModel {
  final int id; // Master ID (1 to 500)
  final String questionText;
  final List<String> options; // Exactly 4 options: [A, B, C, D]
  final int correctAnswerIndex; // 0 for A, 1 for B, 2 for C, 3 for D
  final String subject;
  final String difficulty;

  const QuestionModel({
    required this.id,
    required this.questionText,
    required this.options,
    required this.correctAnswerIndex,
    required this.subject,
    this.difficulty = 'Medium',
  });

  factory QuestionModel.fromJson(Map<String, dynamic> json) {
    return QuestionModel(
      id: json['id'] as int? ?? 0,
      questionText: json['questionText'] as String? ?? '',
      options: (json['options'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      correctAnswerIndex: json['correctAnswerIndex'] as int? ?? 0,
      subject: json['subject'] as String? ?? 'General',
      difficulty: json['difficulty'] as String? ?? 'Medium',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'questionText': questionText,
      'options': options,
      'correctAnswerIndex': correctAnswerIndex,
      'subject': subject,
      'difficulty': difficulty,
    };
  }
}

/// Represents the complete generated exam package for a specific candidate
class CandidateExamSetModel {
  final CandidateModel candidate;
  final String serialNumber; // Unique across all pages e.g. SL-2026-001
  final String bookletCode; // Booklet Set e.g. SET-A, SET-B, etc.
  final List<QuestionModel> questions; // 100 questions in candidate-specific shuffled order
  final Map<int, int> candidateToMasterIndexMap; // Candidate Q# (1..100) -> Master Question ID

  const CandidateExamSetModel({
    required this.candidate,
    required this.serialNumber,
    required this.bookletCode,
    required this.questions,
    required this.candidateToMasterIndexMap,
  });
}
