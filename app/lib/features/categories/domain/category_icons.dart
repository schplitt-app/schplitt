import 'package:material_ui/material_ui.dart';
import 'package:schplitt/l10n/app_localizations.dart';

/// The icons a group's own category can have (ADR 0005), by the keys in
/// `api/category-icons.json` and in its order; a test compares them.
/// Keys this version does not know show as `tag`.
const categoryIcons = <String, IconData>{
  'basket': Icons.shopping_basket_outlined,
  'restaurant': Icons.restaurant_outlined,
  'bus': Icons.directions_bus_outlined,
  'bed': Icons.hotel_outlined,
  'ticket': Icons.local_activity_outlined,
  'bag': Icons.shopping_bag_outlined,
  'home': Icons.home_outlined,
  'key': Icons.key_outlined,
  'bolt': Icons.bolt_outlined,
  'health': Icons.medical_services_outlined,
  'gift': Icons.card_giftcard_outlined,
  'tag': Icons.label_outline,
  'fuel': Icons.local_gas_station_outlined,
  'car': Icons.directions_car_outlined,
  'parking': Icons.local_parking_outlined,
  'plane': Icons.flight_outlined,
  'train': Icons.train_outlined,
  'bike': Icons.pedal_bike_outlined,
  'coffee': Icons.local_cafe_outlined,
  'drinks': Icons.local_bar_outlined,
  'ski': Icons.downhill_skiing_outlined,
  'beach': Icons.beach_access_outlined,
  'sport': Icons.fitness_center_outlined,
  'music': Icons.music_note_outlined,
  'culture': Icons.museum_outlined,
  'pet': Icons.pets_outlined,
  'child': Icons.child_friendly_outlined,
  'education': Icons.school_outlined,
  'phone': Icons.smartphone_outlined,
  'wifi': Icons.wifi_outlined,
  'tools': Icons.build_outlined,
  'cleaning': Icons.cleaning_services_outlined,
  'clothes': Icons.checkroom_outlined,
  'haircut': Icons.content_cut_outlined,
  'pharmacy': Icons.medication_outlined,
  'donation': Icons.volunteer_activism_outlined,
  'insurance': Icons.shield_outlined,
  'camera': Icons.photo_camera_outlined,
  'game': Icons.sports_esports_outlined,
  'film': Icons.movie_outlined,
};

/// The icon of each built-in category, by its key.
const builtInCategoryIcons = <String, String>{
  'groceries': 'basket',
  'restaurants': 'restaurant',
  'transport': 'bus',
  'accommodation': 'bed',
  'activities': 'ticket',
  'shopping': 'bag',
  'household': 'home',
  'rent': 'key',
  'utilities': 'bolt',
  'health': 'health',
  'gifts': 'gift',
  'other': 'tag',
};

/// What the icon [key] shows, for screen readers.
String categoryIconLabel(AppLocalizations l10n, String key) =>
    l10n.categoryIconName(key);
