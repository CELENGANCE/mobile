import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

class Transactions extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get name => text()();

  IntColumn get amount => integer()();

  TextColumn get category => text()();

  TextColumn get type => text()();

  IntColumn get createdAt => integer()();

  IntColumn get lastFetched => integer().nullable()();
}

@DriftDatabase(tables: [Transactions])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 1;

  Future<int> insertTransaction({
    required String name,
    required int amount,
    required String category,
    required String type,
  }) {
    return into(transactions).insert(
      TransactionsCompanion.insert(
        name: name,
        amount: amount,
        category: category,
        type: type,
        createdAt: DateTime.now().toUtc().millisecondsSinceEpoch,
      ),
    );
  }

  Future<void> saveTransactions(List<TransactionsCompanion> items) async {
    await transaction(() async {
      await delete(transactions).go();
      if (items.isNotEmpty) {
        await batch((batch) {
          batch.insertAll(
            transactions,
            items,
            mode: InsertMode.insertOrReplace,
          );
        });
      }
    });
  }

  TransactionsCompanion transactionToCompanion({
    required int id,
    required String name,
    required int amount,
    required String category,
    required String type,
  }) {
    return TransactionsCompanion.insert(
      id: Value(id),
      name: name,
      amount: amount,
      category: category,
      type: type,
      createdAt: DateTime.now().toUtc().millisecondsSinceEpoch,
      lastFetched: Value(DateTime.now().toUtc().millisecondsSinceEpoch),
    );
  }

  Stream<List<Transaction>> watchAllTransactions() {
    return select(transactions).watch();
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    return driftDatabase(
      name: 'celengance',
      web: kIsWeb
          ? DriftWebOptions(
              sqlite3Wasm: Uri.parse('sqlite3.wasm'),
              driftWorker: Uri.parse('drift_worker.js'),
            )
          : null,
    );
  });
}
