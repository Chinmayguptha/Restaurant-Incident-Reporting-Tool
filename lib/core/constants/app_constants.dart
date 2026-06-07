class AppConstants {
  static const appName = 'IncidentHub';
  static const appTagline = 'Restaurant Operations Incident Reporting';

  static const categories = [
    'POS Issue',
    'Delivery Delay',
    'Inventory',
    'Kitchen Equipment',
    'Customer Complaint',
    'Staff Issue',
    'Other',
  ];

  static const severities = ['Low', 'Medium', 'High', 'Critical'];

  static const statuses = ['Open', 'In Progress', 'Resolved', 'Closed'];

  static const roles = ['staff', 'manager', 'admin'];

  static const geminiApiKeyDefine = 'GEMINI_API_KEY';

  static const defaultStores = [
    {'name': 'California Burrito — Downtown', 'city': 'Los Angeles', 'address': '123 Main St'},
    {'name': 'California Burrito — Westside', 'city': 'Santa Monica', 'address': '456 Ocean Ave'},
    {'name': 'California Burrito — Valley', 'city': 'Burbank', 'address': '789 Ventura Blvd'},
  ];
}
