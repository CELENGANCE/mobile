class TransactionService {
  // tempat menyimpan semua transaksi
  static List<Map<String, dynamic>> transactions = [];

  // menambahkan transaksi baru
  static void addTransaction({
    required String name,

    required int amount,

    required String category,
  }) {
    transactions.add({"name": name, "amount": amount, "category": category});
  }

  // menghitung total semua pengeluaran
  static int getTotalExpense() {
    int total = 0;

    for (var item in transactions) {
      total += item["amount"] as int;
    }

    return total;
  }

  // menghitung kemampuan menabung
  static int getSavingAmount(int income) {
    return income - getTotalExpense();
  }

  // menghitung pengeluaran berdasarkan kategori
  static Map<String, int> getCategorySummary() {
    Map<String, int> summary = {};

    for (var item in transactions) {
      String category = item["category"];

      int amount = item["amount"];

      if (summary.containsKey(category)) {
        summary[category] = summary[category]! + amount;
      } else {
        summary[category] = amount;
      }
    }

    return summary;
  }

  // mencari kategori pengeluaran terbesar
  static String getBiggestCategory() {
    if (transactions.isEmpty) {
      return "Belum ada transaksi";
    }

    Map<String, int> summary = getCategorySummary();

    String biggest = summary.keys.first;

    for (var category in summary.keys) {
      if (summary[category]! > summary[biggest]!) {
        biggest = category;
      }
    }

    return biggest;
  }
}
