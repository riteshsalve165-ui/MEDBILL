import 'package:material_ui/material_ui.dart';
import 'package:medbill_core/medbill_core.dart';

import 'app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final client = LiveErpClient();
  runApp(
    MedbillBillingApp(
      auth: LiveErpAuth(client),
      repository: LiveErpRepository(client: client),
    ),
  );
}
