// Plain classes for the JSON that the MaidUp backend sends.
typedef Json = Map<String, dynamic>;

List<T> listOf<T>(dynamic value, T Function(Json) make) => [for (final item in (value as List? ?? [])) make(Json.from(item as Map))];
List<String> texts(dynamic value) => [for (final item in (value as List? ?? [])) '$item'];
String _id(dynamic value) => value is Map ? '${value['_id']}' : '$value';

class User {
  User.fromJson(Json j)
      : id = '${j['id'] ?? j['_id']}',
        name = j['name'] ?? '',
        email = j['email'] ?? '',
        phone = j['phone'] ?? '',
        role = j['role'] ?? 'customer',
        isBlocked = j['isBlocked'] == true;
  final String id, name, email, phone, role;
  final bool isBlocked;
  String get firstName => name.split(' ').first;
}

class Service {
  Service.fromJson(Json j)
      : id = '${j['_id']}',
        name = j['name'] ?? '',
        description = j['description'] ?? '',
        basePrice = (j['basePrice'] as num? ?? 0).toInt(),
        blocks = (j['blocks'] as num? ?? 1).toInt(),
        includes = texts(j['includes']),
        icon = j['icon'] ?? 'other',
        isActive = j['isActive'] != false;
  final String id, name, description, icon;
  final int basePrice, blocks;
  final List<String> includes;
  final bool isActive;
}

class Extra {
  Extra.fromJson(Json j) : id = '${j['id']}', name = j['name'], price = (j['price'] as num).toInt();
  final String id, name;
  final int price;
}

class Cleaner {
  Cleaner.fromJson(Json j)
      : id = '${j['id']}',
        name = j['name'] ?? '',
        bio = j['bio'] ?? '',
        experience = (j['experience'] as num? ?? 0).toInt(),
        services = listOf(j['services'], Service.fromJson),
        areas = texts(j['areas']),
        rating = (j['averageRating'] as num? ?? 0).toDouble(),
        reviewCount = (j['reviewCount'] as num? ?? 0).toInt(),
        jobsDone = (j['jobsDone'] as num? ?? 0).toInt(),
        startingPrice = (j['startingPrice'] as num? ?? 0).toInt(),
        look = j['look'] ?? 'cap';
  final String id, name, bio, look;
  final int experience, reviewCount, jobsDone, startingPrice;
  final double rating;
  final List<Service> services;
  final List<String> areas;
}

class Review {
  Review.fromJson(Json j)
      : rating = (j['rating'] as num).toInt(),
        comment = j['comment'] ?? '',
        customer = j['customer'] ?? 'Customer',
        service = j['service'] ?? '',
        createdAt = '${j['createdAt']}';
  final int rating;
  final String comment, customer, service, createdAt;
}

class Slot {
  Slot.fromJson(Json j) : start = j['start'], label = j['label'], free = j['free'] == true;
  final String start, label;
  final bool free;
}

class Day {
  Day.fromJson(Json j) : date = j['date'], slots = listOf(j['slots'], Slot.fromJson);
  final String date;
  final List<Slot> slots;
  bool get isFree => slots.any((s) => s.free);
}

class Booking {
  Booking.fromJson(Json j)
      : id = '${j['_id']}',
        customerName = (j['customer'] as Map?)?['name'] ?? 'Customer',
        customerPhone = (j['customer'] as Map?)?['phone'] ?? '',
        cleanerId = _id(j['cleaner']),
        cleanerName = (j['cleaner'] as Map?)?['name'] ?? 'Cleaner',
        cleanerPhone = (j['cleaner'] as Map?)?['phone'] ?? '',
        cleanerLook = (j['cleaner'] as Map?)?['look'] ?? 'cap',
        serviceId = _id(j['service']),
        serviceName = j['serviceName'],
        date = j['date'],
        slotLabel = j['slotLabel'],
        address = j['address']['text'],
        area = j['address']['area'],
        notes = j['notes'] ?? '',
        extras = listOf(j['extras'], Extra.fromJson),
        totalPrice = (j['totalPrice'] as num).toInt(),
        status = j['status'],
        cancelledBy = j['cancelledBy'] ?? '',
        isReviewed = j['isReviewed'] == true;
  final String id, customerName, customerPhone, cleanerId, cleanerName, cleanerPhone, cleanerLook, serviceId, serviceName;
  final String date, slotLabel, address, area, notes, status, cancelledBy;
  final List<Extra> extras;
  final int totalPrice;
  final bool isReviewed;

  static const steps = ['Pending', 'Confirmed', 'In Progress', 'Completed'];
  bool get isOpen => steps.contains(status) && status != 'Completed';
  bool get canCancel => status == 'Pending' || status == 'Confirmed';
}

class Profile {
  Profile.fromJson(Json j)
      : bio = j['bio'] ?? '',
        experience = (j['experience'] as num? ?? 0).toInt(),
        services = texts(j['services']),
        areas = texts(j['areas']),
        availability = {for (final day in weekdays) day: texts((j['availability'] as Map?)?[day])},
        daysOff = texts(j['daysOff']),
        status = j['status'] ?? 'pending',
        look = j['look'] ?? 'cap';
  static const weekdays = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];
  final String bio, status, look;
  final int experience;
  final List<String> services, areas, daysOff;
  final Map<String, List<String>> availability;
  bool get isEmpty => services.isEmpty || areas.isEmpty;
  bool get hasHours => availability.values.any((blocks) => blocks.isNotEmpty);
}

class Notice {
  Notice.fromJson(Json j)
      : title = j['title'],
        message = j['message'],
        isRead = j['isRead'] == true,
        createdAt = '${j['createdAt']}';
  final String title, message, createdAt;
  final bool isRead;
}
