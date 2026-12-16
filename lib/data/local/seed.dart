part of 'app_database.dart';

const _defaultCategories = {
  'income': ['Salary', 'Business', 'Allowance', 'Gifts', 'Other Income'],
  'expense': [
    'Food',
    'Groceries',
    'Transportation',
    'Bills',
    'Shopping',
    'Health',
    'Entertainment',
    'Education',
    'Other Expense',
  ],
};

// Runs only in the initial creation transaction. Reopening must never restore
// a default category the user has edited or soft-deleted.
Future<void> _seedLocalSpace(AppDatabase db) async {
  const uuid = Uuid();
  final userId = uuid.v4();
  final spaceId = uuid.v4();

  await db
      .into(db.users)
      .insert(
        UsersCompanion.insert(
          id: userId,
          displayName: 'Me',
          createdBy: userId,
          updatedBy: userId,
        ),
      );
  await db
      .into(db.spaces)
      .insert(
        SpacesCompanion.insert(
          id: spaceId,
          name: 'Personal',
          isHidden: const Value(true),
          createdBy: userId,
          updatedBy: userId,
        ),
      );
  await db
      .into(db.spaceMembers)
      .insert(
        SpaceMembersCompanion.insert(
          id: uuid.v4(),
          spaceId: spaceId,
          userId: userId,
          role: 'owner',
          createdBy: userId,
          updatedBy: userId,
        ),
      );
  await db.batch((batch) {
    batch.insertAll(db.categories, [
      for (final group in _defaultCategories.entries)
        for (final name in group.value)
          CategoriesCompanion.insert(
            id: uuid.v4(),
            spaceId: spaceId,
            name: name,
            type: group.key,
            isDefault: const Value(true),
            createdBy: userId,
            updatedBy: userId,
          ),
    ]);
  });
}
