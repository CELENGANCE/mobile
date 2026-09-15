class AIAnalyzer {
  static String generateInsight({
    required int income,

    required int expense,

    required int targetPrice,

    required int duration,

    required String biggestCategory,
  }) {
    int monthlySaving = income - expense;

    if (monthlySaving <= 0) {
      return """

Kondisi Keuangan Perlu Perhatian


Pengeluaran kamu sudah melebihi atau sama dengan pendapatan.


Kategori pengeluaran terbesar:

$biggestCategory


Saran:

Kurangi pengeluaran dan atur ulang target tabungan agar lebih realistis.


""";
    }

    int requiredSaving = targetPrice ~/ duration;

    double expenseRatio = 0;

    if (income > 0) {
      expenseRatio = (expense / income) * 100;
    }

    int estimatedMonth = targetPrice ~/ monthlySaving;

    if (monthlySaving >= requiredSaving) {
      return """

Target Kamu Aman


Kemampuan menabung:

Rp$monthlySaving/bulan


Kebutuhan minimal:

Rp$requiredSaving/bulan


Estimasi target tercapai:

$estimatedMonth bulan


Pengeluaran kamu menggunakan sekitar:

${expenseRatio.toStringAsFixed(0)}% dari pendapatan.


Pertahankan pola keuangan saat ini agar target tercapai.


""";
    } else {
      int difference = requiredSaving - monthlySaving;

      return """

Target Berpotensi Terlambat


Kemampuan menabung:

Rp$monthlySaving/bulan


Kebutuhan minimal:

Rp$requiredSaving/bulan


Kekurangan:

Rp$difference/bulan


Pengeluaran terbesar:

$biggestCategory


Saran AI:

Kurangi pengeluaran pada kategori $biggestCategory
atau tingkatkan pemasukan agar target tetap tercapai.


""";
    }
  }
}
