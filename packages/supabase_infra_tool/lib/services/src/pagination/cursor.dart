part of 'pagination_mixin.dart';

class Cursor {
  Cursor.create({
    int page = 0,
    int pageSize = paginationLimit,
    int count = 0,
  })  : _page = page,
        _pageSize = pageSize,
        _count = count;

  int _page;
  int _pageSize;
  int _count;

  int get page => _page;
  int get count => _count;
  int get pageSize => _pageSize;

  void updateCursor({required int page, int? pageSize}) {
    _page = page;
    _pageSize = pageSize ?? _pageSize;
  }

  void reset([int? count]) {
    _page = 0;
    _count = count ?? _count;
  }

  void incrementPage({int incrementValue = 1}) {
    _page += incrementValue;
  }

  PostgrestTransformBuilder<List<Map<String, dynamic>>> buildSupabaseQuery(
    PostgrestBaseQuery seed, {
    String? orderColumn,
  }) {
    final int start = _page == 0 ? 0 : (_page - 1) * _pageSize;
    return orderColumn == null
        ? seed.range(start, start + _pageSize - 1)
        : seed.order(orderColumn).range(start, start + _pageSize - 1);
  }
}
