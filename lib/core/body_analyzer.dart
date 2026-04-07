import 'dart:math';

class UserProfile {
  final double height; // cm
  final int age;
  final bool isMale;

  UserProfile({
    required this.height,
    required this.age,
    required this.isMale,
  });
}

class BodyAnalyzer {
  static Map<String, dynamic> calculate({
    required double weight,
    required List<int> impedanceValues,
    required UserProfile profile,
  }) {
    // Защита
    if (weight <= 0 || weight > 300 || impedanceValues.isEmpty) {
      print("ERROR: Invalid input - weight: $weight, impedance: $impedanceValues");
      return {};
    }

    double height = profile.height;
    int age = profile.age;
    bool isMale = profile.isMale;

    print("DEBUG BIA: height=$height, age=$age, isMale=$isMale, weight=$weight");

    // BMI
    double heightM = height / 100.0;
    double bmi = weight / (heightM * heightM);

    // Импеданс — фильтруем и берём среднее
    List<int> processed = impedanceValues.map((v) {
      // Если значение слишком большое — делим на 100 (возможно приходит в 0.01 Ом)
      if (v > 2000) return v ~/ 100;
      // Если нулевое — пропускаем
      if (v <= 0) return 0;
      return v;
    }).where((v) => v > 0).toList();

    if (processed.isEmpty) processed = [450];

    double resistance = processed.reduce((a, b) => a + b) / processed.length;
    print("DEBUG BIA: processed impedance values: $processed");
    print("DEBUG BIA: average resistance: $resistance Ohms");

    // Ключевой параметр: индекс импеданса H²/R
    double impIndex = (height * height) / resistance;
    print("DEBUG BIA: impedance index H²/R = $impIndex");

    // FFM по уравнению Deurenberg (научно валидировано)
    double sex = isMale ? 1.0 : 0.0;
    double ffm = -4.104 + (0.518 * impIndex) + (0.231 * weight) + (4.229 * sex);

    print("DEBUG BIA: raw FFM = $ffm");

    // Защита от нереальных значений
    ffm = ffm.clamp(weight * 0.30, weight * 0.98);
    print("DEBUG BIA: clamped FFM = $ffm kg");

    // Процент жира
    double fatMass = weight - ffm;
    double bodyFat = (fatMass / weight * 100).clamp(2.0, 50.0);
    print("DEBUG BIA: body fat = $bodyFat%");

    // Вода в организме (TBW)
    double tbw = ffm * (isMale ? 0.73 : 0.69);
    double water = (tbw / weight * 100);

    // Скелетная мышечная масса (~50-52% от FFM)
    double muscleMass = ffm * (isMale ? 0.52 : 0.48);
    double muscle = (muscleMass / weight * 100);

    // BMR (Mifflin-St Jeor)
    double bmr = isMale
        ? 10 * weight + 6.25 * height - 5 * age + 5
        : 10 * weight + 6.25 * height - 5 * age - 161;

    // Дополнительные метрики
    double boneMass = weight * (isMale ? 0.035 : 0.028) *
        (1 - age / 200).clamp(0.7, 1.0);

    double visceralFat = (bodyFat * 0.25 + age * 0.1).clamp(1.0, 30.0);
    double protein = (muscleMass * 0.20 / weight * 100).clamp(8.0, 25.0);

    double normalFat = isMale ? 15.0 : 22.0;
    double bodyAge = (age + (bodyFat - normalFat) * 0.5).clamp(age - 5, age + 25);

    double idealFat = isMale ? 12.0 : 20.0;
    double bodyHealth = (100 - (bodyFat - idealFat).abs() * 3).clamp(0.0, 100.0);

    // Сегменты тела (упрощённое распределение)
    double m = muscleMass;
    double m_la = m * 0.11;
    double m_ra = m * 0.11;
    double m_ll = m * 0.18;
    double m_rl = m * 0.18;
    double m_tr = m * 0.42;

    return {
      "bmi": bmi,
      "bodyFat": bodyFat,
      "water": water,
      "muscle": muscle,
      "bmr": bmr,
      "boneMass": boneMass,
      "visceralFat": visceralFat,
      "protein": protein,
      "bodyAge": bodyAge,
      "bodyHealth": bodyHealth,
      "m_la": m_la,
      "m_ra": m_ra,
      "m_ll": m_ll,
      "m_rl": m_rl,
      "m_tr": m_tr,
    };
  }
}