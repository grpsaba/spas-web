import 'installation_detail_widgets.dart' show installationPersonName;
import 'installation_order.dart';

String installationZoneName(InstallationOrder order) =>
    order.zone?['name']?.toString().trim() ?? '';

List<String> installationSupervisorNames(InstallationOrder order) => [
      installationPersonName(order.supervisor),
      installationPersonName(order.supervisor2),
    ].where((name) => name.isNotEmpty).toList();
