import 'package:material_ui/material_ui.dart';
import 'package:medbill_core/medbill_core.dart';

import 'app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    MedbillBillingApp(
      auth: SampleBillingAuth(),
      repository: SampleMedbillRepository(),
    ),
  );
}
