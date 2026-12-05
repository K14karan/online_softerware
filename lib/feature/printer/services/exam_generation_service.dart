import 'dart:math';
import 'package:online_exam/feature/admitCard/model/candidate_model.dart';
import 'package:online_exam/feature/printer/model/question_model.dart';
import 'package:online_exam/feature/printer/service/question_repository.dart';

class ExamGenerationService {
  final QuestionRepository _repository;

  ExamGenerationService({QuestionRepository? repository})
    : _repository = repository ?? LocalQuestionRepository();

  // Cache for the current active exam session's master 100 questions
  static List<QuestionModel>? _currentSessionMaster100;
  static int? _activeSessionSeed;

  /// Resets or creates a new exam session by picking a new set of 100 random questions from 500
  // Future<List<QuestionModel>> initializeExamSession({bool forceNew = false, int? sessionSeed}) async {
  //   if (!forceNew && _currentSessionMaster100 != null && _currentSessionMaster100!.length == 100) {
  //     return _currentSessionMaster100!;
  //   }
  //   _activeSessionSeed = sessionSeed ?? DateTime.now().millisecondsSinceEpoch;
  //   _currentSessionMaster100 = await _repository.getExamSessionQuestions(
  //     count: 100,
  //     seed: _activeSessionSeed,
  //   );
  //   return _currentSessionMaster100!;
  // }

  /// for 10 question
  Future<List<QuestionModel>> initializeExamSession({
    bool forceNew = false,
    int? sessionSeed,
  }) async {
    if (!forceNew &&
        _currentSessionMaster100 != null &&
        _currentSessionMaster100!.length == 10) {
      return _currentSessionMaster100!;
    }
    _activeSessionSeed = sessionSeed ?? DateTime.now().millisecondsSinceEpoch;
    _currentSessionMaster100 = await _repository.getExamSessionQuestions(
      count: 10,
      seed: _activeSessionSeed,
    );
    return _currentSessionMaster100!;
  }

  /// Get the current session's master 100 questions
  // Future<List<QuestionModel>> getMasterQuestions() async {
  //   if (_currentSessionMaster100 == null ||
  //       _currentSessionMaster100!.length != 100) {
  //     await initializeExamSession();
  //   }
  //   return _currentSessionMaster100!;
  // }

  // for 10 question get
  Future<List<QuestionModel>> getMasterQuestions() async {
    if (_currentSessionMaster100 == null || _currentSessionMaster100!.length != 10) {
      await initializeExamSession();
    }
    return _currentSessionMaster100!;
  }
  /// Returns 5 pre-configured demo candidates with distinct Roll Numbers and metadata
  static List<CandidateModel> getDemoCandidates() {
    return [
      CandidateModel(
        image: "https://i.pravatar.cc/300?img=11",
        name: "Rahul Sharma",
        rollNo: "26080101",
        category: "General",
        gender: "Male",
        examination: "National Combined Entrance Examination 2026",
        subject: "Physics, Chemistry, Biology & GK",
        dob: "15-08-1999",
        centre: "Govt Polytechnic College, Delhi",
        room: "Hall-1 (Desk 01)",
        contact: "+91 9876543211",
        reportingTime: "08:30 AM",
        examTime: "09:00 AM - 11:00 AM",
      ),
      CandidateModel(
        image: "https://i.pravatar.cc/300?img=5",
        name: "Priya Singh",
        rollNo: "26080102",
        category: "OBC",
        gender: "Female",
        examination: "National Combined Entrance Examination 2026",
        subject: "Physics, Chemistry, Biology & GK",
        dob: "22-11-2000",
        centre: "Govt Polytechnic College, Delhi",
        room: "Hall-1 (Desk 02)",
        contact: "+91 9876543212",
        reportingTime: "08:30 AM",
        examTime: "09:00 AM - 11:00 AM",
      ),
      CandidateModel(
        image: "https://i.pravatar.cc/300?img=12",
        name: "Amit Patel",
        rollNo: "26080103",
        category: "General",
        gender: "Male",
        examination: "National Combined Entrance Examination 2026",
        subject: "Physics, Chemistry, Biology & GK",
        dob: "05-03-1998",
        centre: "Govt Polytechnic College, Delhi",
        room: "Hall-1 (Desk 03)",
        contact: "+91 9876543213",
        reportingTime: "08:30 AM",
        examTime: "09:00 AM - 11:00 AM",
      ),
      CandidateModel(
        image: "https://i.pravatar.cc/300?img=9",
        name: "Sneha Verma",
        rollNo: "26080104",
        category: "SC",
        gender: "Female",
        examination: "National Combined Entrance Examination 2026",
        subject: "Physics, Chemistry, Biology & GK",
        dob: "18-07-2001",
        centre: "Govt Polytechnic College, Delhi",
        room: "Hall-1 (Desk 04)",
        contact: "+91 9876543214",
        reportingTime: "08:30 AM",
        examTime: "09:00 AM - 11:00 AM",
      ),
      CandidateModel(
        image: "https://i.pravatar.cc/300?img=33",
        name: "Vikas Kumar",
        rollNo: "26080105",
        category: "EWS",
        gender: "Male",
        examination: "National Combined Entrance Examination 2026",
        subject: "Physics, Chemistry, Biology & GK",
        dob: "30-01-1999",
        centre: "Govt Polytechnic College, Delhi",
        room: "Hall-1 (Desk 05)",
        contact: "+91 9876543215",
        reportingTime: "08:30 AM",
        examTime: "09:00 AM - 11:00 AM",
      ),
    ];
  }

  /// Generates the complete CandidateExamSetModel for a specific candidate.
  /// Jumbles the master 100 questions deterministically based on candidate index/seed.
  Future<CandidateExamSetModel> generateCandidateExamSet({
    required CandidateModel candidate,
    required int candidateIndex, // 0 to 4
  }) async {
    final master100 = await getMasterQuestions();

    final bookletCodes = ['SET-A', 'SET-B', 'SET-C', 'SET-D', 'SET-E'];
    final bookletCode = bookletCodes[candidateIndex % bookletCodes.length];
    final cleanRoll = candidate.rollNo
        .replaceAll(RegExp(r'[^0-9A-Za-z]'), '')
        .trim();
    final serialNumber =
        "OMR-2026-${cleanRoll.isNotEmpty ? cleanRoll : (101 + candidateIndex).toString().padLeft(3, '0')}";

    // Deterministic shuffle for each candidate so same candidate gets consistent order
    // while every candidate gets a distinct permutation of the 100 questions.
    final candidateSeed =
        (_activeSessionSeed ?? 1000) + (candidateIndex + 1) * 7919;
    final random = Random(candidateSeed);

    final List<QuestionModel> candidateQuestions = List<QuestionModel>.from(
      master100,
    )..shuffle(random);

    // Build index mapping: Candidate Question # (1..100) -> Master Question ID
    final Map<int, int> indexMap = {};
    for (int i = 0; i < candidateQuestions.length; i++) {
      indexMap[i + 1] = candidateQuestions[i].id;
    }

    return CandidateExamSetModel(
      candidate: candidate,
      serialNumber: serialNumber,
      bookletCode: bookletCode,
      questions: candidateQuestions,
      candidateToMasterIndexMap: indexMap,
    );
  }

  /// Generates all 5 candidate exam sets at once
  Future<List<CandidateExamSetModel>> generateAll5CandidateSets() async {
    final candidates = getDemoCandidates();
    final List<CandidateExamSetModel> sets = [];
    for (int i = 0; i < candidates.length; i++) {
      final examSet = await generateCandidateExamSet(
        candidate: candidates[i],
        candidateIndex: i,
      );
      sets.add(examSet);
    }
    return sets;
  }
}
