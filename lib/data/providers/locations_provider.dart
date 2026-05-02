import 'package:nahdat_aliraq/data/models/api_models.dart';
import 'package:nahdat_aliraq/data/services/api_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart'; 


class LocationsNotifier extends AsyncNotifier<List<ParkingLocation>> {

  @override
  Future<List<ParkingLocation>> build() async {
    final locations=await ApiService().getLocations();
    return locations;
    
  }

  Future<void> refresh() async {
  ref.invalidateSelf();
}
}

final locationsProvider = AsyncNotifierProvider<LocationsNotifier, List<ParkingLocation>>(
  LocationsNotifier.new,
);