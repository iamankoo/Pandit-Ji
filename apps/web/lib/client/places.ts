// Reference coordinates of city centres for entering a birthplace or a Panchang place. The
// calculation engine takes coordinates only; nothing is looked up from an outside service.

export interface Place {
  name: string;
  latitude: number;
  longitude: number;
  timezone: string;
}

const IST = "Asia/Kolkata";

export const PLACES: Place[] = [
  ["Agra", 27.1767, 78.0081],
  ["Ahmedabad", 23.0225, 72.5714],
  ["Amritsar", 31.634, 74.8723],
  ["Bengaluru", 12.9716, 77.5946],
  ["Bhopal", 23.2599, 77.4126],
  ["Bhubaneswar", 20.2961, 85.8245],
  ["Chandigarh", 30.7333, 76.7794],
  ["Chennai", 13.0827, 80.2707],
  ["Delhi", 28.6139, 77.209],
  ["Guwahati", 26.1445, 91.7362],
  ["Hyderabad", 17.385, 78.4867],
  ["Indore", 22.7196, 75.8577],
  ["Jaipur", 26.9124, 75.7873],
  ["Kanpur", 26.4499, 80.3319],
  ["Kochi", 9.9312, 76.2673],
  ["Kolkata", 22.5726, 88.3639],
  ["Lucknow", 26.8467, 80.9462],
  ["Ludhiana", 30.901, 75.8573],
  ["Mumbai", 19.076, 72.8777],
  ["Nagpur", 21.1458, 79.0882],
  ["Patna", 25.5941, 85.1376],
  ["Pune", 18.5204, 73.8567],
  ["Raipur", 21.2514, 81.6296],
  ["Ranchi", 23.3441, 85.3096],
  ["Surat", 21.1702, 72.8311],
  ["Varanasi", 25.3176, 82.9739],
].map(([name, latitude, longitude]) => ({
  name: name as string,
  latitude: latitude as number,
  longitude: longitude as number,
  timezone: IST,
}));
