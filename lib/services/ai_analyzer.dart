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

Financial Condition Needs Attention


Your expenses are equal to or higher than your income.


Highest expense category:

$biggestCategory


AI Recommendation:

Reduce unnecessary spending and adjust your saving goal to make it more realistic.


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

Your Goal is On Track


Monthly Saving Capacity:

Rp$monthlySaving


Required Monthly Saving:

Rp$requiredSaving


Estimated Goal Completion:

$estimatedMonth months


Your expenses use around:

${expenseRatio.toStringAsFixed(0)}% of your income.


Keep maintaining your current financial habits to achieve your goal.


""";
    } else {
      int difference = requiredSaving - monthlySaving;

      return """

Your Goal May Need Adjustment


Monthly Saving Capacity:

Rp$monthlySaving


Required Monthly Saving:

Rp$requiredSaving


Monthly Gap:

Rp$difference


Highest Expense Category:

$biggestCategory


AI Recommendation:

Reduce spending in the $biggestCategory category or increase your income to stay on track.


""";
    }
  }
}
