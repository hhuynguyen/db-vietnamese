/// Một ga/điểm dừng. [id] có thể rỗng với ga mặc định (khi đó dùng tọa độ hoặc tra lại theo tên).
class Station {
  const Station({required this.name, this.id, this.city, this.lat, this.lon, this.isMyLocation = false});

  /// Vị trí hiện tại của người dùng. Làm tròn 4 chữ số (~10 m): đủ để tìm đường đi bộ,
  /// không gửi tọa độ quá chính xác và giúp bộ nhớ đệm trùng khóa hơn.
  factory Station.myLocation(double lat, double lon) => Station(
    name: myLocationName,
    lat: double.parse(lat.toStringAsFixed(4)),
    lon: double.parse(lon.toStringAsFixed(4)),
    isMyLocation: true,
  );

  static const myLocationName = 'Vị trí hiện tại';

  final String name;
  final String? id;
  final String? city;
  final double? lat;
  final double? lon;

  /// Điểm đi theo GPS (không phải ga): không lưu vào "ga quen thuộc"/"gần đây", không tra lại mã ga.
  final bool isMyLocation;

  bool get hasCoordinates => lat != null && lon != null;

  factory Station.fromJson(Map<String, dynamic> json) => Station(
    name: json['name'] as String,
    id: json['id'] as String?,
    city: json['city'] as String?,
    lat: (json['lat'] as num?)?.toDouble(),
    lon: (json['lon'] as num?)?.toDouble(),
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    if (id != null) 'id': id,
    if (city != null) 'city': city,
    if (lat != null) 'lat': lat,
    if (lon != null) 'lon': lon,
  };

  /// Hai ga được coi là một nếu trùng tên (mã ga có thể đổi theo năm dữ liệu).
  bool sameAs(Station other) => isMyLocation || other.isMyLocation
      ? isMyLocation && other.isMyLocation && lat == other.lat && lon == other.lon
      : name.toLowerCase() == other.name.toLowerCase();

  @override
  bool operator ==(Object other) =>
      other is Station &&
      other.name == name &&
      other.id == id &&
      other.isMyLocation == isMyLocation &&
      (!isMyLocation || (other.lat == lat && other.lon == lon));

  @override
  int get hashCode => Object.hash(name, id, isMyLocation, isMyLocation ? lat : null, isMyLocation ? lon : null);

  @override
  String toString() => 'Station($name)';
}

/// Các ga lớn hay dùng, hiển thị khi người dùng chưa lưu ga quen thuộc nào.
const defaultFavoriteStations = <Station>[
  Station(name: 'Berlin Hbf', city: 'Berlin', lat: 52.525, lon: 13.369),
  Station(name: 'München Hbf', city: 'München', lat: 48.1399, lon: 11.5575),
  Station(name: 'Frankfurt (Main) Hbf', city: 'Frankfurt am Main', lat: 50.1071, lon: 8.6638),
  Station(name: 'Hamburg Hbf', city: 'Hamburg', lat: 53.5530, lon: 10.0069),
  Station(name: 'Köln Hbf', city: 'Köln', lat: 50.9430, lon: 6.9589),
  Station(name: 'Leipzig Hbf', city: 'Leipzig', lat: 51.3455, lon: 12.3820),
];
