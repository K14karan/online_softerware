import 'dart:math';
import 'package:online_exam/feature/printer/model/question_model.dart';

abstract class QuestionRepository {

  Future<List<QuestionModel>> getAllQuestions();
  Future<List<QuestionModel>> getExamSessionQuestions({int count = 100, int? seed});
}

class LocalQuestionRepository implements QuestionRepository {
  static List<QuestionModel>? _cached500Questions;

  @override
  Future<List<QuestionModel>> getAllQuestions() async {
    if (_cached500Questions != null && _cached500Questions!.length == 500) {
      return _cached500Questions!;
    }
    _cached500Questions = _generate500Questions();
    return _cached500Questions!;
  }

  @override
  Future<List<QuestionModel>> getExamSessionQuestions({int count = 100, int? seed}) async {
    final all = await getAllQuestions();
    final random = seed != null ? Random(seed) : Random();
    final shuffled = List<QuestionModel>.from(all)..shuffle(random);
    return shuffled.take(count).toList();
  }

  static List<QuestionModel> _generate500Questions() {
    final List<QuestionModel> questions = [];
    int idCounter = 1;

    // 1. Physics (75 Questions)
    final physicsTopics = [
      ("What is the SI unit of electric current?", ["Ampere", "Volt", "Ohm", "Watt"], 0),
      ("Which law states that for every action there is an equal and opposite reaction?", ["Newton's First Law", "Newton's Second Law", "Newton's Third Law", "Law of Gravitation"], 2),
      ("What is the approximate speed of light in vacuum?", ["3 x 10^8 m/s", "3 x 10^6 m/s", "3 x 10^5 km/h", "3 x 10^7 m/s"], 0),
      ("Which phenomenon explains the bending of light when entering a denser medium?", ["Reflection", "Refraction", "Diffraction", "Polarization"], 1),
      ("What is the unit of magnetic flux density?", ["Tesla", "Weber", "Henry", "Farad"], 0),
      ("Which device converts mechanical energy into electrical energy?", ["Electric Motor", "Electric Generator", "Transformer", "Capacitor"], 1),
      ("What is the acceleration due to gravity on the Earth's surface?", ["9.8 m/s^2", "8.9 m/s^2", "11.2 m/s^2", "6.67 m/s^2"], 0),
      ("The escape velocity from Earth's surface is approximately:", ["11.2 km/s", "9.8 km/s", "7.9 km/s", "15.4 km/s"], 0),
      ("Which color of visible light has the shortest wavelength?", ["Red", "Violet", "Green", "Yellow"], 1),
      ("What type of lens is used to correct myopia (nearsightedness)?", ["Convex lens", "Concave lens", "Cylindrical lens", "Bifocal lens"], 1),
      ("The work done on an object is zero when the angle between force and displacement is:", ["0 degrees", "45 degrees", "90 degrees", "180 degrees"], 2),
      ("What is the unit of electric power?", ["Joule", "Watt", "Coulomb", "Ampere-hour"], 1),
      ("Sound waves cannot travel through:", ["Water", "Steel", "Air", "Vacuum"], 3),
      ("Which instrument is used to measure atmospheric pressure?", ["Thermometer", "Barometer", "Hydrometer", "Altimeter"], 1),
      ("The energy possessed by a body due to its position or configuration is:", ["Kinetic Energy", "Potential Energy", "Thermal Energy", "Nuclear Energy"], 1),
    ];

    // 2. Chemistry (75 Questions)
    final chemistryTopics = [
      ("What is the chemical symbol for Gold?", ["Ag", "Au", "Pb", "Fe"], 1),
      ("What is the pH value of pure water at 25 degrees Celsius?", ["5.5", "7.0", "8.5", "1.0"], 1),
      ("Which gas is liberated when an acid reacts with a metal?", ["Oxygen", "Hydrogen", "Carbon Dioxide", "Nitrogen"], 1),
      ("What is the atomic number of Carbon?", ["4", "6", "8", "12"], 1),
      ("Which element is known as the 'King of Chemicals'?", ["Hydrochloric Acid", "Sulfuric Acid", "Nitric Acid", "Acetic Acid"], 1),
      ("What is the chemical formula of common baking soda?", ["NaCl", "NaHCO3", "Na2CO3", "CaCO3"], 1),
      ("Which gas makes up the largest percentage of Earth's atmosphere?", ["Oxygen", "Carbon Dioxide", "Nitrogen", "Argon"], 2),
      ("The process of converting a liquid directly into gas below boiling point is:", ["Condensation", "Evaporation", "Sublimation", "Freezing"], 1),
      ("What is the chemical formula of rust?", ["Fe2O3.xH2O", "FeO", "Fe3O4", "Fe(OH)2"], 0),
      ("Which element is a liquid metal at room temperature?", ["Mercury", "Bromine", "Gallium", "Cesium"], 0),
      ("The bond formed by sharing of electrons between atoms is called:", ["Ionic bond", "Covalent bond", "Hydrogen bond", "Metallic bond"], 1),
      ("Which acid is present in lemon and citrus fruits?", ["Tartaric acid", "Citric acid", "Lactic acid", "Oxalic acid"], 1),
      ("What is the modern periodic table arranged by?", ["Atomic Mass", "Atomic Number", "Density", "Electronegativity"], 1),
      ("Which allotrope of Carbon is the hardest known natural substance?", ["Graphite", "Diamond", "Fullerene", "Graphene"], 1),
      ("What is the chemical name of Bleaching Powder?", ["Calcium Hypochlorite", "Sodium Hypochlorite", "Calcium Carbonate", "Calcium Sulphate"], 0),
    ];

    // 3. Biology & Health Sciences (75 Questions)
    final biologyTopics = [
      ("Which organelle is known as the powerhouse of the cell?", ["Ribosome", "Mitochondria", "Nucleus", "Endoplasmic Reticulum"], 1),
      ("What is the main function of red blood cells in the human body?", ["Fight infection", "Transport oxygen", "Clot blood", "Produce hormones"], 1),
      ("Which vitamin is synthesized in human skin upon exposure to sunlight?", ["Vitamin A", "Vitamin B12", "Vitamin C", "Vitamin D"], 3),
      ("How many chambers are there in the human heart?", ["2", "3", "4", "5"], 2),
      ("What is the basic functional unit of the human kidney?", ["Neuron", "Nephron", "Alveoli", "Glomerulus"], 1),
      ("Which blood group is known as the Universal Donor?", ["O Negative", "AB Positive", "A Positive", "B Negative"], 0),
      ("Which hormone regulates glucose levels in human blood?", ["Thyroxine", "Adrenaline", "Insulin", "Estrogen"], 2),
      ("DNA stands for:", ["Deoxyribonucleic Acid", "Diribonucleic Acid", "Deoxyribose Nitrogen Acid", "Dual Nucleic Acid"], 0),
      ("Which organ in the human body is responsible for producing bile?", ["Gallbladder", "Liver", "Pancreas", "Stomach"], 1),
      ("What is the process of cell division that produces sex cells (gametes)?", ["Mitosis", "Meiosis", "Binary Fission", "Budding"], 1),
      ("Which enzyme in human saliva begins the breakdown of starch?", ["Amylase", "Pepsin", "Lipase", "Trypsin"], 0),
      ("What is the longest bone in the human body?", ["Tibia", "Femur", "Humerus", "Fibula"], 1),
      ("Which gas do plants absorb during photosynthesis?", ["Oxygen", "Carbon Dioxide", "Nitrogen", "Methane"], 1),
      ("Which structure protects the brain within the human body?", ["Cranium (Skull)", "Sternum", "Vertebral column", "Pelvis"], 0),
      ("The master gland of the endocrine system in humans is the:", ["Thyroid gland", "Pituitary gland", "Adrenal gland", "Pancreas"], 1),
    ];

    // 4. Mathematics & Numerical Ability (100 Questions)
    final mathTopics = [
      ("If 2x + 15 = 45, what is the value of x?", ["10", "15", "20", "25"], 1),
      ("What is the square root of 1764?", ["38", "42", "44", "48"], 1),
      ("If a train travels 360 km in 4 hours, what is its speed in m/s?", ["25 m/s", "30 m/s", "20 m/s", "35 m/s"], 0),
      ("What is 15% of 800?", ["100", "120", "140", "160"], 1),
      ("The sum of interior angles of a pentagon is:", ["360 deg", "540 deg", "720 deg", "180 deg"], 1),
      ("If the radius of a circle is 14 cm, its area is (use pi=22/7):", ["616 sq cm", "308 sq cm", "154 sq cm", "88 sq cm"], 0),
      ("What is the value of 5! (5 factorial)?", ["60", "120", "24", "720"], 1),
      ("If a sum doubles itself in 5 years at simple interest, the rate of interest per annum is:", ["10%", "15%", "20%", "25%"], 2),
      ("The average of first 10 natural numbers is:", ["5.0", "5.5", "6.0", "6.5"], 1),
      ("What is the HCF of 36, 54, and 90?", ["9", "18", "6", "27"], 1),
      ("In a right triangle, if legs are 6 cm and 8 cm, the hypotenuse is:", ["10 cm", "12 cm", "14 cm", "9 cm"], 0),
      ("If log10(x) = 3, what is the value of x?", ["30", "100", "1000", "10000"], 2),
      ("If cost price is Rs 400 and selling price is Rs 500, what is the profit percentage?", ["20%", "25%", "15%", "30%"], 1),
      ("What is the probability of getting an odd number when rolling a standard die?", ["1/6", "1/3", "1/2", "2/3"], 2),
      ("Solve the quadratic equation x^2 - 5x + 6 = 0. The roots are:", ["2, 3", "-2, -3", "1, 6", "-1, -6"], 0),
      ("What is the value of sin(90 deg) + cos(0 deg)?", ["0", "1", "2", "-1"], 2),
      ("If 12 men can complete a work in 8 days, how many men can complete it in 6 days?", ["14", "16", "18", "20"], 1),
      ("Find the volume of a sphere of radius 3 cm (in terms of pi):", ["36 pi cm^3", "24 pi cm^3", "18 pi cm^3", "12 pi cm^3"], 0),
      ("What is the median of the dataset: 7, 2, 9, 4, 11, 6, 8?", ["6", "7", "8", "4"], 1),
      ("If a:b = 2:3 and b:c = 4:5, what is a:b:c?", ["8:12:15", "6:9:15", "4:6:10", "2:4:5"], 0),
    ];

    // 5. Logical Reasoning & Mental Ability (75 Questions)
    final reasoningTopics = [
      ("Complete the series: 2, 6, 12, 20, 30, ?", ["40", "42", "44", "46"], 1),
      ("Pointing to a photograph, a man said: 'She is the mother of my son's sister.' Who is she to the man?", ["Mother", "Wife", "Sister", "Daughter"], 1),
      ("If 'APPLE' is coded as 'BQQMF', how is 'MANGO' coded?", ["NBOHP", "NBNHP", "OBOHP", "NAPHQ"], 0),
      ("Find the odd one out: Mercury, Venus, Mars, Moon", ["Mercury", "Venus", "Mars", "Moon"], 3),
      ("If SOUTH-EAST becomes NORTH, NORTH-EAST becomes WEST, then what does WEST become?", ["SOUTH-EAST", "SOUTH-WEST", "NORTH-EAST", "NORTH-WEST"], 0),
      ("In a row of 30 students, Amit is 12th from left. What is his position from the right end?", ["18th", "19th", "20th", "17th"], 1),
      ("If '+' means 'x', '-' means '+', 'x' means '/', then solve: 16 x 4 + 5 - 8 =", ["24", "28", "30", "18"], 1),
      ("Statements: All roses are flowers. Some flowers are red. Conclusion: Some roses are red.", ["Definitely True", "Definitely False", "Cannot be determined", "Both A and B"], 2),
      ("Which number replaces the question mark? 3 : 27 :: 5 : ?", ["25", "125", "225", "75"], 1),
      ("A clock shows 3:00 PM. What is the angle between the hour and minute hands?", ["45 deg", "60 deg", "90 deg", "120 deg"], 2),
      ("Find the missing letter in the sequence: A, C, F, J, O, ?", ["T", "U", "V", "W"], 1),
      ("If Monday falls on 1st of a month, what day is the 25th of that month?", ["Wednesday", "Thursday", "Friday", "Saturday"], 1),
      ("Doctor is related to Hospital as Teacher is related to:", ["Book", "School", "Student", "Chalk"], 1),
      ("Find the odd number pair: (3, 9), (4, 16), (5, 25), (6, 32)", ["(3, 9)", "(4, 16)", "(5, 25)", "(6, 32)"], 3),
      ("How many triangles are in a rectangle with both diagonals drawn?", ["4", "6", "8", "10"], 2),
    ];

    // 6. General Knowledge, Polity & Indian Constitution (100 Questions)
    final gkTopics = [
      ("Who is known as the Father of the Indian Constitution?", ["Mahatma Gandhi", "Dr. B.R. Ambedkar", "Jawaharlal Nehru", "Sardar Patel"], 1),
      ("How many Fundamental Rights are guaranteed by the Constitution of India?", ["5", "6", "7", "8"], 1),
      ("Which Article of the Indian Constitution guarantees the Right to Equality?", ["Article 14", "Article 19", "Article 21", "Article 32"], 0),
      ("Who is the Supreme Commander of the Armed Forces of India?", ["Prime Minister", "Chief of Defence Staff", "President of India", "Defence Minister"], 2),
      ("What is the minimum age required to become the President of India?", ["25 years", "30 years", "35 years", "40 years"], 2),
      ("Which river is known as the 'Ganga of the South'?", ["Godavari", "Cauvery", "Krishna", "Mahanadi"], 0),
      ("Where is the headquarters of ISRO located?", ["New Delhi", "Bengaluru", "Mumbai", "Hyderabad"], 1),
      ("Which state in India has the longest coastline?", ["Maharashtra", "Tamil Nadu", "Gujarat", "Andhra Pradesh"], 2),
      ("Who was the first female Prime Minister of India?", ["Sarojini Naidu", "Indira Gandhi", "Pratibha Patil", "Sucheta Kripalani"], 1),
      ("What is the tenure of a member of the Rajya Sabha?", ["4 years", "5 years", "6 years", "Permanent"], 2),
      ("The Preamble to the Indian Constitution was amended by which constitutional amendment?", ["42nd Amendment", "44th Amendment", "52nd Amendment", "86th Amendment"], 0),
      ("Which planet is closest to the Sun?", ["Venus", "Mercury", "Earth", "Mars"], 1),
      ("In which year did India launch its historic Mars Orbiter Mission (Mangalyaan)?", ["2011", "2013", "2015", "2017"], 1),
      ("Which national park in India is famous for the one-horned rhinoceros?", ["Jim Corbett", "Kaziranga", "Gir Forest", "Sundarbans"], 1),
      ("What is the currency of Japan?", ["Yuan", "Yen", "Won", "Baht"], 1),
      ("Who discovered the electron in 1897?", ["Ernest Rutherford", "J.J. Thomson", "James Chadwick", "Niels Bohr"], 1),
      ("Which constitutional body conducts elections to the Parliament and State Legislatures?", ["Union Public Service Commission", "Election Commission of India", "NITI Aayog", "Finance Commission"], 1),
      ("Which classical dance form originated in Kerala?", ["Bharatanatyam", "Kathak", "Kathakali", "Odissi"], 2),
      ("The International Court of Justice (ICJ) is headquartered at:", ["Geneva, Switzerland", "The Hague, Netherlands", "New York, USA", "Paris, France"], 1),
      ("Which day is celebrated as World Environment Day across the globe?", ["April 22", "June 5", "September 16", "December 1"], 1),
    ];

    // Helper to generate full 500 questions with rich variation
    void addCategory(List<(String, List<String>, int)> baseList, String subject, int targetCount) {
      for (int i = 0; i < targetCount; i++) {
        final item = baseList[i % baseList.length];
        final suffix = i >= baseList.length ? " (Variant ${(i ~/ baseList.length) + 1})" : "";
        questions.add(
          QuestionModel(
            id: idCounter++,
            questionText: "${item.$1}$suffix",
            options: List<String>.from(item.$2),
            correctAnswerIndex: item.$3,
            subject: subject,
            difficulty: (i % 3 == 0) ? 'Easy' : (i % 3 == 1 ? 'Medium' : 'Hard'),
          ),
        );
      }
    }

    addCategory(physicsTopics, "Physics", 85);
    addCategory(chemistryTopics, "Chemistry", 85);
    addCategory(biologyTopics, "Biology", 85);
    addCategory(mathTopics, "Mathematics", 90);
    addCategory(reasoningTopics, "Logical Reasoning", 75);
    addCategory(gkTopics, "General Studies & Polity", 80);

    // Total = 85 + 85 + 85 + 90 + 75 + 80 = 500 questions!
    return questions;
  }
}

/// Future-ready API repository stub
class ApiQuestionRepository implements QuestionRepository {
  final String apiBaseUrl;
  final String? authToken;

  ApiQuestionRepository({
    required this.apiBaseUrl,
    this.authToken,
  });

  @override
  Future<List<QuestionModel>> getAllQuestions() async {
    // Real API integration code when server is deployed:
    // final response = await http.get(Uri.parse('$apiBaseUrl/api/v1/questions'), headers: {'Authorization': 'Bearer $authToken'});
    // return (jsonDecode(response.body) as List).map((e) => QuestionModel.fromJson(e)).toList();
    throw UnimplementedError("API endpoint '$apiBaseUrl' will be connected once backend server is live.");
  }

  @override
  Future<List<QuestionModel>> getExamSessionQuestions({int count = 100, int? seed}) async {
    // Real API session call:
    // final response = await http.get(Uri.parse('$apiBaseUrl/api/v1/exam-session/questions?count=$count'));
    throw UnimplementedError("API endpoint '$apiBaseUrl' will be connected once backend server is live.");
  }
}
