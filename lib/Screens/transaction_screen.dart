import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/transaction_provider.dart';

class TransactionScreen extends StatefulWidget {
  const TransactionScreen({super.key});

  @override
  State<TransactionScreen> createState() => _TransactionScreenState();
}

class _TransactionScreenState extends State<TransactionScreen> {
  final TextEditingController nameController = TextEditingController();

  final TextEditingController amountController = TextEditingController();

  String selectedCategory = "Food";

  final List<String> categories = [
    "Food",
    "Transportation",
    "Entertainment",
    "Shopping",
    "Others",
  ];

  @override
  void dispose() {
    nameController.dispose();

    amountController.dispose();

    super.dispose();
  }

  void saveTransaction() {
    if (nameController.text.isEmpty || amountController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please complete transaction data")),
      );

      return;
    }

    final amount = int.tryParse(amountController.text);

    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter a valid amount")),
      );

      return;
    }

    context.read<TransactionProvider>().addTransaction(
      name: nameController.text,

      amount: amount,

      category: selectedCategory,
    );

    nameController.clear();

    amountController.clear();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Transaction saved successfully")),
    );
  }

  @override
  Widget build(BuildContext context) {
    final transactionProvider = context.watch<TransactionProvider>();

    return Scaffold(
      backgroundColor: const Color(0xffF7FAF7),

      appBar: AppBar(
        title: const Text(
          "Add Transaction",

          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            const Text(
              "Track Your Expenses",

              style: TextStyle(
                fontSize: 26,

                fontWeight: FontWeight.bold,

                color: Color(0xff063B1E),
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              "Record your spending to improve AI insights",

              style: TextStyle(color: Colors.grey),
            ),

            const SizedBox(height: 30),

            _inputField(
              controller: nameController,

              label: "Transaction Name",

              hint: "Example: Lunch",

              icon: Icons.receipt_long,
            ),

            const SizedBox(height: 16),

            _inputField(
              controller: amountController,

              label: "Amount",

              hint: "Example: 25000",

              icon: Icons.payments,

              number: true,
            ),

            const SizedBox(height: 16),

            DropdownButtonFormField<String>(
              value: selectedCategory,

              decoration: InputDecoration(
                labelText: "Category",

                prefixIcon: const Icon(Icons.category),

                filled: true,

                fillColor: Colors.white,

                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),

                  borderSide: BorderSide.none,
                ),
              ),

              items: categories.map((category) {
                return DropdownMenuItem(value: category, child: Text(category));
              }).toList(),

              onChanged: (value) {
                setState(() {
                  selectedCategory = value!;
                });
              },
            ),

            const SizedBox(height: 25),

            SizedBox(
              width: double.infinity,

              child: ElevatedButton(
                onPressed: saveTransaction,

                child: const Text("Save Transaction"),
              ),
            ),

            const SizedBox(height: 35),

            const Text(
              "Transaction History",

              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 15),

            if (transactionProvider.transactions.isEmpty)
              Container(
                width: double.infinity,

                padding: const EdgeInsets.all(30),

                decoration: BoxDecoration(
                  color: Colors.white,

                  borderRadius: BorderRadius.circular(20),
                ),

                child: const Column(
                  children: [
                    Icon(Icons.receipt_long, size: 45, color: Colors.grey),

                    SizedBox(height: 10),

                    Text(
                      "No transactions yet",

                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              )
            else
              ListView.builder(
                shrinkWrap: true,

                physics: const NeverScrollableScrollPhysics(),

                itemCount: transactionProvider.transactions.length,

                itemBuilder: (context, index) {
                  final item = transactionProvider.transactions[index];

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),

                    decoration: BoxDecoration(
                      color: Colors.white,

                      borderRadius: BorderRadius.circular(18),
                    ),

                    child: ListTile(
                      leading: Container(
                        width: 42,

                        height: 42,

                        decoration: BoxDecoration(
                          color: const Color(0xffE4F1E6),

                          borderRadius: BorderRadius.circular(12),
                        ),

                        child: const Icon(
                          Icons.money_off,

                          color: Color(0xff063B1E),
                        ),
                      ),

                      title: Text(
                        item.name,

                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),

                      subtitle: Text(item.category),

                      trailing: Text(
                        "Rp${item.amount}",

                        style: const TextStyle(
                          fontWeight: FontWeight.bold,

                          color: Color(0xff063B1E),
                        ),
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _inputField({
    required TextEditingController controller,

    required String label,

    required String hint,

    required IconData icon,

    bool number = false,
  }) {
    return TextField(
      controller: controller,

      keyboardType: number ? TextInputType.number : TextInputType.text,

      decoration: InputDecoration(
        labelText: label,

        hintText: hint,

        prefixIcon: Icon(icon),

        filled: true,

        fillColor: Colors.white,

        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),

          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}
