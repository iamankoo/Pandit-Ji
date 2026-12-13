// Reference coordinates of city centres; the same list as the web app. Nothing is looked up from
// an outside service.

class Place {
  const Place(
    this.name,
    this.latitude,
    this.longitude, [
    this.timezone = 'Asia/Kolkata',
  ]);

  final String name;
  final double latitude;
  final double longitude;
  final String timezone;
}

const places = [
  Place('Agra', 27.1767, 78.0081),
  Place('Ahmedabad', 23.0225, 72.5714),
  Place('Amritsar', 31.634, 74.8723),
  Place('Bengaluru', 12.9716, 77.5946),
  Place('Bhopal', 23.2599, 77.4126),
  Place('Bhubaneswar', 20.2961, 85.8245),
  Place('Chandigarh', 30.7333, 76.7794),
  Place('Chennai', 13.0827, 80.2707),
  Place('Delhi', 28.6139, 77.209),
  Place('Guwahati', 26.1445, 91.7362),
  Place('Hyderabad', 17.385, 78.4867),
  Place('Indore', 22.7196, 75.8577),
  Place('Jaipur', 26.9124, 75.7873),
  Place('Kanpur', 26.4499, 80.3319),
  Place('Kochi', 9.9312, 76.2673),
  Place('Kolkata', 22.5726, 88.3639),
  Place('Lucknow', 26.8467, 80.9462),
  Place('Ludhiana', 30.901, 75.8573),
  Place('Mumbai', 19.076, 72.8777),
  Place('Nagpur', 21.1458, 79.0882),
  Place('Patna', 25.5941, 85.1376),
  Place('Pune', 18.5204, 73.8567),
  Place('Raipur', 21.2514, 81.6296),
  Place('Ranchi', 23.3441, 85.3096),
  Place('Surat', 21.1702, 72.8311),
  Place('Varanasi', 25.3176, 82.9739),
];

const domains = [
  'CAREER',
  'LOVE',
  'MARRIAGE',
  'EDUCATION',
  'FINANCE',
  'TRAVEL',
  'PERSONAL_LIFE',
];

/// Areas about relationships ask for an explicit adult confirmation; age is never inferred.
const adultDomains = {'LOVE', 'MARRIAGE'};
