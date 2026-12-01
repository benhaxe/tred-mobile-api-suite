import 'package:supabase_flutter/supabase_flutter.dart';

part 'cursor.dart';

typedef PostgrestBaseQuery = PostgrestFilterBuilder<List<Map<String, dynamic>>>;

const paginationLimit = 50;

mixin SupabasePaginationMixin<Data> {
  PostgrestBaseQuery get query;

  late final Cursor cursor = Cursor.create(pageSize: size);

  int get size => paginationLimit;

  String? get orderColumn => null;

  Future<List<Data>> requestDelegate(bool fetchAFresh) async {
    if (fetchAFresh || cursor.count == 0) {
      final count = (await query.count(CountOption.exact)).count;
      cursor.reset(count);
    }
    final data = await cursor.buildSupabaseQuery(query, orderColumn: orderColumn);
    if (data.isEmpty) return [];
    cursor.incrementPage();
    return dataConverterDelegate(data);
  }

  List<Data> dataConverterDelegate(List<Map<String, Object?>> data);
}
