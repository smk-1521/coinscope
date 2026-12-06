/// The state every data-driven screen can be in.
enum ViewStatus { initial, loading, success, empty, error }

/// Where the backend got the data from (see backend README).
enum DataSource { live, cache, stale, mock, unknown }

DataSource dataSourceFromString(String? value) {
  switch (value) {
    case 'live':
      return DataSource.live;
    case 'cache':
      return DataSource.cache;
    case 'stale':
      return DataSource.stale;
    case 'mock':
      return DataSource.mock;
    default:
      return DataSource.unknown;
  }
}
